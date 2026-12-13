#!/usr/bin/env python3
"""Boot a COPY of the guest under Linux QEMU. Never presented as iOS execution."""
import json
from pathlib import Path
import shutil
import socket
import struct
import subprocess
import time
import uuid
import shlex
from PIL import Image

SOURCE = Path("/input")
OUTPUT = Path("/evidence")
NONCE = "orbit-local-guest-smoke"

WINDOW_TITLES = r'''
import ctypes as c,json
x=c.CDLL("libX11.so.6")
x.XOpenDisplay.argtypes=[c.c_char_p];x.XOpenDisplay.restype=c.c_void_p
x.XDefaultRootWindow.argtypes=[c.c_void_p];x.XDefaultRootWindow.restype=c.c_ulong
x.XQueryTree.argtypes=[c.c_void_p,c.c_ulong,c.POINTER(c.c_ulong),c.POINTER(c.c_ulong),c.POINTER(c.POINTER(c.c_ulong)),c.POINTER(c.c_uint)]
x.XFetchName.argtypes=[c.c_void_p,c.c_ulong,c.POINTER(c.c_void_p)]
x.XInternAtom.argtypes=[c.c_void_p,c.c_char_p,c.c_int];x.XInternAtom.restype=c.c_ulong
x.XGetWindowProperty.argtypes=[c.c_void_p,c.c_ulong,c.c_ulong,c.c_long,c.c_long,c.c_int,c.c_ulong,c.POINTER(c.c_ulong),c.POINTER(c.c_int),c.POINTER(c.c_ulong),c.POINTER(c.c_ulong),c.POINTER(c.c_void_p)]
x.XFree.argtypes=[c.c_void_p]
x.XCloseDisplay.argtypes=[c.c_void_p]
d=x.XOpenDisplay(b":0")
if not d: print(json.dumps(["Display unavailable"]));raise SystemExit(0)
titles=[];actual=c.c_ulong();fmt=c.c_int();count=c.c_ulong();after=c.c_ulong();value=c.c_void_p()
atom=x.XInternAtom(d,b"_NET_CLIENT_LIST",1)
title_atom=x.XInternAtom(d,b"_NET_WM_NAME",1)
if atom and x.XGetWindowProperty(d,x.XDefaultRootWindow(d),atom,0,100,0,0,c.byref(actual),c.byref(fmt),c.byref(count),c.byref(after),c.byref(value))==0 and value.value:
    windows=c.cast(value,c.POINTER(c.c_ulong))
    for i in range(min(count.value,100)):
        name=c.c_void_p()
        title_type=c.c_ulong();title_fmt=c.c_int();title_count=c.c_ulong();title_after=c.c_ulong()
        if title_atom and x.XGetWindowProperty(d,windows[i],title_atom,0,4096,0,0,c.byref(title_type),c.byref(title_fmt),c.byref(title_count),c.byref(title_after),c.byref(name))==0 and name.value:
            titles.append(c.string_at(name.value,title_count.value).decode(errors="replace"));x.XFree(name)
        elif x.XFetchName(d,windows[i],c.byref(name)) and name.value:
            titles.append(c.string_at(name.value).decode(errors="replace"));x.XFree(name)
    x.XFree(value)
x.XCloseDisplay(d);print(json.dumps(titles))
'''

def read_exact(connection, length):
    result = bytearray()
    while len(result) < length:
        part = connection.recv(length-len(result))
        if not part: raise EOFError("Guest connection closed")
        result.extend(part)
    return bytes(result)

def rpc(kind, target="", value=""):
    with socket.create_connection(("127.0.0.1",5909),timeout=8) as connection:
        connection.settimeout(35)
        request_id=uuid.uuid4().hex
        request={"id":request_id, "nonce":NONCE,"kind":kind,"target":target,"value":value}
        connection.sendall(json.dumps(request).encode()+b"\n")
        with connection.makefile("rb") as stream:
            for _ in range(16):
                line=stream.readline(131073)
                if not line: raise EOFError("Guest bridge disconnected")
                if len(line)>131072: raise ValueError("Oversized reply")
                response=json.loads(line)
                if response.get("nonce") != NONCE: raise ValueError("Mismatched bridge session")
                if response.get("id") != request_id: continue
                if "error" in response: raise RuntimeError(response["error"])
                return response["output"]
        raise ValueError("No matching guest bridge reply")

def screenshot(name="guest-linux-desktop.png"):
    with socket.create_connection(("127.0.0.1",5907),timeout=8) as connection:
        connection.settimeout(20)
        version=read_exact(connection,12)
        if version != b"RFB 003.008\n": raise ValueError("Unexpected RFB version")
        connection.sendall(version)
        count=read_exact(connection,1)[0]
        types=read_exact(connection,count)
        if 1 not in types: raise ValueError("No loopback security type")
        connection.sendall(b"\x01")
        if read_exact(connection,4) != b"\0\0\0\0": raise ValueError("RFB security failed")
        connection.sendall(b"\x01")
        header=read_exact(connection,24)
        width,height=struct.unpack(">HH",header[:4])
        read_exact(connection,struct.unpack(">I",header[20:24])[0])
        connection.sendall(bytes([0,0,0,0,32,24,0,1,0,255,0,255,0,255,16,8,0,0,0,0]))
        connection.sendall(bytes([2,0,0,1,0,0,0,0]))
        connection.sendall(struct.pack(">BBHHHH",3,0,0,0,width,height))
        pixels=bytearray(width*height*4)
        while True:
            message=read_exact(connection,1)[0]
            if message == 2: continue
            if message == 3:
                cut=read_exact(connection,7);read_exact(connection,struct.unpack(">I",cut[3:])[0]);continue
            if message != 0: raise ValueError("Unsupported RFB update")
            update=read_exact(connection,3)
            count=struct.unpack(">H",update[1:])[0]
            for _ in range(count):
                x,y,w,h,encoding=struct.unpack(">HHHHi",read_exact(connection,12))
                if encoding!=0 or x+w>width or y+h>height: raise ValueError("Invalid raw rectangle")
                data=read_exact(connection,w*h*4)
                for row in range(h): pixels[((row+y)*width+x)*4:((row+y)*width+x+w)*4]=data[row*w*4:(row+1)*w*4]
            image=Image.frombytes("RGB",(width,height),bytes(pixels),"raw","BGRX")
            image.save(OUTPUT/name)
            # This signature belongs only to Welcome.html at this test resolution.
            # A browser window title can precede content rendering on a slow guest.
            form_ready=(width==1280 and height==800 and
                        all(image.getpixel(point)==(255,255,255) for point in [(400,459),(310,440),(580,475)]))
            return {"width":width,"height":height,"fixtureFieldRendered":form_ready}

def pointer_state():
    script = r'''import ctypes as c,json
x=c.CDLL("libX11.so.6");x.XOpenDisplay.argtypes=[c.c_char_p];x.XOpenDisplay.restype=c.c_void_p
x.XDefaultRootWindow.argtypes=[c.c_void_p];x.XDefaultRootWindow.restype=c.c_ulong
x.XQueryPointer.argtypes=[c.c_void_p,c.c_ulong,c.POINTER(c.c_ulong),c.POINTER(c.c_ulong),c.POINTER(c.c_int),c.POINTER(c.c_int),c.POINTER(c.c_int),c.POINTER(c.c_int),c.POINTER(c.c_uint)]
x.XGetInputFocus.argtypes=[c.c_void_p,c.POINTER(c.c_ulong),c.POINTER(c.c_int)]
d=x.XOpenDisplay(b":0");root=c.c_ulong();child=c.c_ulong();rx=c.c_int();ry=c.c_int();wx=c.c_int();wy=c.c_int();mask=c.c_uint()
x.XQueryPointer(d,x.XDefaultRootWindow(d),c.byref(root),c.byref(child),c.byref(rx),c.byref(ry),c.byref(wx),c.byref(wy),c.byref(mask))
focus=c.c_ulong();revert=c.c_int();x.XGetInputFocus(d,c.byref(focus),c.byref(revert))
print(json.dumps({"x":rx.value,"y":ry.value,"buttons":mask.value,"focusWindow":focus.value}))'''
    return rpc("command",value="python3 -c "+shlex.quote(script))


def controlled_form_input():
    # Coordinates belong solely to this controlled evaluation page at 1280x800,
    # never to the product's general-purpose agent/controller implementation.
    with socket.create_connection(("127.0.0.1",5907),timeout=8) as connection:
        connection.settimeout(15)
        version=read_exact(connection,12);connection.sendall(version)
        count=read_exact(connection,1)[0];types=read_exact(connection,count)
        if 1 not in types: raise ValueError("No loopback RFB input security type")
        connection.sendall(b"\x01")
        if read_exact(connection,4)!=b"\0\0\0\0": raise ValueError("Input security failed")
        connection.sendall(b"\x01")
        header=read_exact(connection,24);read_exact(connection,struct.unpack(">I",header[20:24])[0])
        # QEMU initializes this client's absolute pointer mode in SetEncodings.
        # The native adapter already sends this after ServerInit; input-only
        # clients must do so too, even when they do not request a frame.
        connection.sendall(bytes([2,0,0,1,0,0,0,0]));time.sleep(.1)
        connection.sendall(struct.pack(">BBHH",5,0,400,459));time.sleep(1)
        connection.sendall(struct.pack(">BBHH",5,1,400,459));time.sleep(1)
        connection.sendall(struct.pack(">BBHH",5,0,400,459))
        time.sleep(3)
        after_click=pointer_state()
        screenshot("guest-after-click.png")
        for character in "copper kite":
            connection.sendall(struct.pack(">BBHI",4,1,0,ord(character)));time.sleep(.15)
            connection.sendall(struct.pack(">BBHI",4,0,0,ord(character)));time.sleep(.15)
        time.sleep(3)
        screenshot("guest-after-type.png")
        connection.sendall(struct.pack(">BBHH",5,0,700,459));time.sleep(1)
        connection.sendall(struct.pack(">BBHH",5,1,700,459));time.sleep(1)
        connection.sendall(struct.pack(">BBHH",5,0,700,459))
        time.sleep(5)
        return {"afterFieldClick":after_click,"afterButtonClick":pointer_state()}

def main():
    OUTPUT.mkdir(parents=True,exist_ok=True)
    print("Creating isolated overlay for guest smoke boot",flush=True)
    subprocess.run(["qemu-img","create","-f","qcow2","-F","raw","-b",str(SOURCE/"rootfs.img"),"/tmp/orbit-smoke.qcow2"],check=True)
    argv=["qemu-system-x86_64","-machine","q35","-accel","tcg,thread=single","-cpu","qemu64","-m","1024","-smp","1",
          "-kernel",str(SOURCE/"GuestBoot/vmlinuz-virt"),"-initrd",str(SOURCE/"GuestBoot/initramfs-virt"),
          "-append",f"root=/dev/vda rw console=ttyS0 modules=virtio_pci,virtio_blk,ext4 orbit_nonce={NONCE}",
          "-drive","file=/tmp/orbit-smoke.qcow2,if=virtio,format=qcow2,cache=writeback","-device","virtio-vga",
          "-device","usb-ehci","-device","usb-tablet","-netdev","user,id=net0","-device","virtio-net-pci,netdev=net0",
          "-display","none","-vnc","127.0.0.1:7","-chardev","socket,id=agent,host=127.0.0.1,port=5909,server=on,wait=off",
          "-device","virtio-serial-pci","-device","virtserialport,chardev=agent,name=org.orbit.agent",
          "-serial",f"file:{OUTPUT/'guest-boot.log'}"]
    evidence={"environment":"Local Linux Docker/QEMU smoke test on Windows; NOT iOS or the phone", "qemuVersion":subprocess.check_output(["qemu-system-x86_64","--version"],text=True),"status":"starting"}
    with (OUTPUT/"qemu-stderr.log").open("w") as errors:
        process=subprocess.Popen(argv,stderr=errors,stdout=errors)
        try:
            deadline=time.monotonic()+240
            while True:
                if process.poll() is not None: raise RuntimeError("QEMU exited before readiness")
                try:
                    if rpc("ping")=="ready": break
                except (OSError,ValueError,EOFError,RuntimeError): pass
                if time.monotonic()>deadline: raise TimeoutError("Guest bridge was not ready within the smoke budget")
                time.sleep(2)
            print("Guest bridge ready; checking real guest files and commands",flush=True)
            evidence["uname"]=rpc("command",value="uname -a")
            evidence["firefoxVersion"]=rpc("command",value="firefox-esr --version")
            evidence["write"]=rpc("writeFile",target="smoke-check.txt",value="A real local guest file.")
            evidence["read"]=rpc("readFile",target="smoke-check.txt")
            if evidence["read"] != "A real local guest file.": raise AssertionError("Guest file contents mismatch")
            browser_deadline=time.monotonic()+150
            for _ in range(35):
                browsers=rpc("command",value="pidof firefox-esr || pidof firefox || true")
                titles=rpc("command",value="python3 -c "+shlex.quote(WINDOW_TITLES))
                if "Orbit local computer check" in titles: break
                if time.monotonic()>browser_deadline: break
                time.sleep(2)
            evidence["browserProcesses"]=browsers
            evidence["windowTitles"]=titles
            evidence["desktopLogs"]=rpc("command",value="cat /var/log/orbit-desktop.log; tail -40 /var/log/orbit-xorg.log")
            if "Orbit local computer check" in titles:
                for _ in range(20):
                    before=screenshot("guest-before-input.png")
                    if before["fixtureFieldRendered"]: break
                    time.sleep(2)
                if not before["fixtureFieldRendered"]: raise AssertionError("Controlled field did not render before input")
                evidence["beforeInput"]=before
                evidence["pointerState"]=controlled_form_input()
                evidence["controlledFormInput"]="RFB click/type/click dispatched. Inspect screenshot for Saved locally: copper kite."
            time.sleep(2)
            evidence["framebuffer"]=screenshot()
            if "Orbit local computer check" not in titles: raise AssertionError("Firefox fixture window did not become visible; inspect desktop logs/image")
            evidence["status"]="Guest bridge/file/command round trip and RFB capture passed; visually inspect desktop image"
            print(evidence["status"],flush=True)
        except Exception as error:
            evidence["status"]="failed";evidence["error"]=str(error)
            print("Smoke failed:",error,flush=True)
            raise
        finally:
            (OUTPUT/"guest-smoke.json").write_text(json.dumps(evidence,indent=2))
            process.terminate()
            try: process.wait(timeout=10)
            except subprocess.TimeoutExpired: process.kill();process.wait()

if __name__ == "__main__": main()
