"""Syntax-only GLSL adaptations shared by uploaded effect importers."""
import re

def helpers(text,prefix):
 names=set(re.findall(r'\b(?:void|float|int|bool|vec[234]|mat[234])\s+(\w+)\s*\(',text))-{'main'}
 for name in sorted(names,key=len,reverse=True):text=re.sub(r'\b'+name+r'\b',prefix+name,text)
 return text

def declarations(text,kind):
 return [(flat or '',typ,name.strip()) for flat,typ,names in re.findall(r'(flat\s+)?'+kind+r'\s+(?:highp\s+)?(\w+)\s+([^;]+);',text) for name in names.split(',')]

def matrix_constructors(text):
 for match in reversed(list(re.finditer(r'\bmat([234])\(',text))):
  n=int(match[1]);start=match.end();depth=0;parts=[];last=start
  for at in range(start,len(text)):
   char=text[at]
   if char==')' and depth==0:
    parts.append(text[last:at]);break
   if char==',' and depth==0:parts.append(text[last:at]);last=at+1
   if char=='(':depth+=1
   elif char==')':depth-=1
  if len(parts)==n*n:
   columns=[f'vec{n}('+','.join(parts[i:i+n])+')' for i in range(0,len(parts),n)]
   text=text[:start]+','.join(columns)+text[at:]
 return text

def unshadow(text,globals):
 # Godot rejects parameter shadowing, which the source GLSL permits.
 pattern=r'\b(?:void|float|int|bool|vec[234]|mat[234])\s+\w+\s*\(([^)]*)\)\s*\{'
 for match in reversed(list(re.finditer(pattern,text))):
  names=[word for word in re.findall(r'\b(?:float|int|bool|vec[234]|mat[234])\s+(\w+)',match[1]) if word in globals]
  if not names:continue
  depth=1;at=match.end()
  while depth:
   if text[at]=='{':depth+=1
   elif text[at]=='}':depth-=1
   at+=1
  body=text[match.start():at]
  for name in names:body=re.sub(r'\b'+name+r'\b','argument_'+name,body)
  text=text[:match.start()]+body+text[at:]
 return text
