"""Publish only the EX action in the existing wardrobe viewer."""
import re
from ruby18 import build,out

if __name__=='__main__':
    rev=build(ex=True)
    hub=out/'character-action-preview.html'
    old=hub.read_bytes()
    text=old.decode()
    entry="    exshot: {name:'EX · 展开镰刀四连射',pages:['ruby-18-ex.html?rev="+rev+"'],player:'gokuIdle',note:'左侧是火柴人适配，中间是 MOD 原帧，右侧为原帧线稿。勾选「叠到 MOD 原帧」检查姿势。'},"
    if 'ruby-18-ex.html' in text:
        text,n=re.subn(r"    exshot: .*ruby-18-ex\.html[^\r\n]*",entry,text)
    else:
        text,n=re.subn(r"(    single: .*ruby-18-single\.html[^\r\n]*)(\r?\n)",lambda m:m[0]+entry+m[2],text)
    assert n==1 and old==hub.read_bytes()
    hub.write_bytes(text.encode())
    print(rev)
