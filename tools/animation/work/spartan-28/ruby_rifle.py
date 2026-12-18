"""Publish the chosen closed-state clip after EX in the existing player."""
import re
from ruby18 import build,out

if __name__=='__main__':
    rev=build(rifle=True)
    hub=out/'character-action-preview.html'
    old=hub.read_bytes()
    text=old.decode()
    entry="    rifle: {name:'闭合枪态 · 三连射',pages:['ruby-18-rifle.html?rev="+rev+"'],player:'gokuIdle',note:'左侧为火柴人适配，中间为 MOD 原帧，右侧为原帧线稿。选段取自原动作第 6 至 41 刻度。'},"
    if 'ruby-18-rifle.html' in text:
        text,n=re.subn(r'    rifle: .*ruby-18-rifle\.html[^\r\n]*',entry,text)
    else:
        assert '    rifle: {' not in text
        text,n=re.subn(r'(    exshot: .*ruby-18-ex\.html[^\r\n]*)(\r?\n)',lambda m:m[0]+entry+m[2],text)
    assert n==1 and old==hub.read_bytes()
    hub.write_bytes(text.encode())
    print(rev)
