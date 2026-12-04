"""Operate the signed-in WhatsApp Web tab through Chrome's accessibility tree."""
import os
import re
import subprocess
import time
import urllib.parse
import winreg

import uiautomation as auto


def _chrome():
    for hive in (winreg.HKEY_CURRENT_USER,winreg.HKEY_LOCAL_MACHINE):
        try:
            with winreg.OpenKey(hive,r"Software\Microsoft\Windows\CurrentVersion\App Paths\chrome.exe") as key:
                return winreg.QueryValueEx(key,None)[0]
        except OSError:
            continue
    raise RuntimeError("Chrome installation missing")


def use(tools, recipient, action="draft", message=""):
    recipient=recipient.strip()
    if not recipient or action not in ("open","draft","send","voice_call","video_call"):
        return "Supply the contact name or international number and a supported action."
    if action in ("draft","send") and not message.strip():
        return "Supply the message first."
    number=re.sub(r"[ +()-]","",recipient)
    phone=bool(re.fullmatch(r"[1-9][0-9]{6,14}",number))
    url="https://web.whatsapp.com/"
    if phone:
        url+="send?"+urllib.parse.urlencode({"phone":number})
    args=[_chrome()]
    profile=os.getenv("NEXA_CHROME_PROFILE")
    if profile: args+=["--profile-directory="+profile]
    subprocess.Popen([*args,url])

    def walk(root):
        stack=[(root,0)]
        for _ in range(2500):
            if not stack: break
            node,depth=stack.pop()
            yield node
            if depth<23: stack.extend((c,depth+1) for c in reversed(node.GetChildren()))

    def snapshot():
        tools._check_abort()
        win=auto.GetForegroundControl()
        if not win or "Chrome_WidgetWin" not in win.ClassName: return []
        docs=[node for node in walk(win) if node.ControlTypeName=="DocumentControl"]
        for doc in docs:
            try:
                location=doc.GetValuePattern().Value
                if urllib.parse.urlsplit(location).hostname=="web.whatsapp.com":
                    return list(walk(doc))
            except (AttributeError,OSError):
                continue
        return []

    def wait_for(matches,timeout=15):
        until=time.monotonic()+timeout
        while time.monotonic()<until:
            nodes=matches(snapshot())
            if len(nodes)==1: return nodes[0]
            if len(nodes)>1: raise RuntimeError("Multiple matching WhatsApp controls; choose the contact manually.")
            time.sleep(.4)
        raise RuntimeError("WhatsApp control unavailable. Check Chrome focus, login and contact selection.")

    def click(node):
        tools._check_abort()
        rect=node.BoundingRectangle
        if rect.width()<=0 or rect.height()<=0: raise RuntimeError("WhatsApp control is off screen.")
        tools._perform_click((rect.left+rect.right)//2,(rect.top+rect.bottom)//2,"left",1)

    with auto.UIAutomationInitializerInThread():
        if not phone:
            search=wait_for(lambda nodes:[n for n in nodes if n.ControlTypeName=="EditControl" and "search" in n.Name.lower()],35)
            click(search)
            tools.press_hotkey("ctrl+a")
            tools.type_text(recipient)
            target=wait_for(lambda nodes:[n for n in nodes if n.Name.casefold()==recipient.casefold() and n.ControlTypeName in ("ListItemControl","TextControl")])
            click(target)

        def editor(nodes):
            return [n for n in nodes if n.ControlTypeName=="EditControl" and "message" in n.Name.lower() and "search" not in n.Name.lower()]
        composer=wait_for(editor,35)
        if action=="open": return "WhatsApp conversation opened; inspect its header to confirm the recipient."
        def depth_is_header(node, composer, box):
            frame=auto.GetForegroundControl().BoundingRectangle
            entry=composer.BoundingRectangle
            return (box.width()>0 and box.height()>0 and box.left>=entry.left-45
                    and box.top<frame.top+min(260,frame.height()*0.32)
                    and box.bottom<entry.top and node.ControlTypeName in ("ButtonControl","HeadingControl"))
        def same_header(nodes):
            for node in nodes:
                value=node.Name.strip()
                if phone: match=re.sub(r"\D","",value)==number
                else: match=value.casefold()==recipient.casefold()
                if match and node.ControlTypeName in ("ButtonControl","TextControl","HeadingControl"):
                    parent=node.GetParentControl()
                    for _ in range(5):
                        if parent is None: break
                        # The conversation header sits above the composer in the right pane.
                        # Chrome sometimes exposes WhatsApp's header as a generic container.
                        box=node.BoundingRectangle
                        compose=editor(nodes)
                        if len(compose)==1 and depth_is_header(node,compose[0],box): return [node]
                        if parent.AriaRole in ("banner","heading","toolbar") or parent.ControlTypeName=="ToolBarControl":
                            return [node]
                        parent=parent.GetParentControl()
            return []
        wait_for(same_header,6)
        if action in ("draft","send"):
            try:
                existing=composer.GetValuePattern().Value.strip()
            except (AttributeError,OSError):
                existing=""
            if existing and existing.casefold() not in ("type a message","message"):
                return "This conversation already has a draft. Review it before replacing or sending."
            click(composer)
            tools.type_text(message)
            if action=="draft": return "Entered the draft in the verified WhatsApp conversation."
            wait_for(same_header,3)
            click(wait_for(lambda ns:[n for n in ns if n.ControlTypeName=="ButtonControl" and n.Name.casefold()=="send"]))
            return "Clicked Send in the verified conversation. Check the outgoing message before reporting delivery."
        label="video call" if action=="video_call" else "voice call"
        click(wait_for(lambda ns:[n for n in ns if n.ControlTypeName=="ButtonControl" and label in n.Name.lower()]))
        return "Clicked the "+label+" control. Check for ringing or a call confirmation."
