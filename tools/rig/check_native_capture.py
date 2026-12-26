"""Check published-port candidates against their recorded rule events, not images alone."""
import argparse
import json
from math import ceil
from pathlib import Path


def check_web_sources(data, record):
 profile=data.get('presentation_profile')
 if profile not in ('web_common_candidate','web_remaining_candidate'):
  return
 def smooth(a,b,t):
  q=max(0,min(1,(t-a)/(b-a)));return q*q*(3-2*q)
 for visual in data['native_visuals']:
  side=visual['source'];skill=visual['id']
  if skill not in ('001','110'):
   continue
  assert 'home' in visual,(record,skill,'missing actual source setup')
  for index,frame in enumerate(data['frames']):
   terminal=index==len(data['frames'])-1
   if terminal:
    assert frame['poses'][side][1]=='Idle' and frame['alpha'][side]==1,(record,'actual normal reset')
    continue
   t=frame['time']-data['lead']
   if skill=='001':
    p=max(0,min(1,(t-.78)/1.06));height=112*4*p*(1-p)*visual['source_factor']
    assert abs(frame['positions'][side][1]-(visual['home'][1]-height))<.002,(record,index,'source jump height')
    if 0<=t<4:
     assert frame['poses'][side][1]=='CommonJumpWeb' and frame['poses'][side][2]==round(max(0,t)*60),(record,index,'source jump exact held cel')
    if 1.1<=t<=1.5:
     assert all(65<=x<=1215 and y>=115 for x,y in frame['cast_bounds']),(record,index,'source jump cast clipped by HUD or viewport')
   elif visual['vanish'] is not None:
    age=t-visual['vanish']
    expected=visual['destination'] if age>=.267 else visual['home']
    assert max(abs(a-b) for a,b in zip(frame['positions'][side][:2],expected))<.002,(record,index,'substitution slid or did not reappear behind target')
    opacity=1-smooth(-.035,0,age) if age<0 else 0 if age<.267 else .28+.72*max(0,min(1,(age-.267)/.4))
    assert abs(frame['alpha'][side]-opacity)<.0001,(record,index,'actual substitution opacity')
    assert frame['facing'][side]==visual['facing']*(-1 if age>=.267 else 1),(record,index,'substitution facing')
    if age>=.267:
     assert all(65<=x<=1215 and y>=115 for x,y in frame['cast_bounds']),(record,index,'reappeared actor clipped by viewport')
   else:
    assert frame['positions'][side][:2]==visual['home'] and frame['alpha'][side]==1,(record,index,'no incoming attack invented a substitution')
 if profile=='web_remaining_candidate':
  for index,frame in enumerate(data['frames']):
   t=frame['time']-data['lead']
   for side in range(2):
    energy=list(data['prepared'][side]['clone_energy'])
    for event in data['events']:
     at=event.get('_native_contact',event.get('_ranged_contact',event.get('_melee_contact',event.get('_legacy_contact',.68))))
     if t+1e-5>=at:energy=list(event['after'][side]['clone_energy'])
    if data['effective'][side]=='133' and t<=.6 and index<len(data['frames'])-1:
     before=data['before'][side]['clone_energy']
     energy=[value if i<len(before) and before[i]>=0 else -1 for i,value in enumerate(energy)]
    count=sum(value>=0 for value in energy)
    assert frame['clones'][side]['count']==count,(record,index,'clone count disagrees with actual birth/contact',side,frame['clones'][side]['count'],count)
    assert sum(unit['visible'] for unit in frame['clones'][side]['units'])==count,(record,index,'visible clone state')

PASSIVE = {'010','011','013','020','022','030','032','033','041','042','122','131','141'}
SPARTAN = {'010','011','012','013','020','021','022','023','030','031','032','033','040','041','042'}


def check_feedback(data, record):
 # The attacker's heal and retaliation can cancel out. Validate each operation
 # before using its signed amount to reconcile the attacker's HP.
 expected = {'020':'counter','022':'heal','032':'trap'}.get(data['id'])
 if not expected or '021' not in data['effective']:
  return
 event, = data['events']
 actor = event['source']
 assert data['effective'][actor]=='021' and event['target']==1-actor, (record,'wrong feedback owner')
 delta=0
 found=[]
 for op in event['feedback']:
  kind=op['kind']
  assert kind in ('heal','counter','trap') and op['side']==actor and op['unit']==event['source_unit']==-1 and op['amount']>0,(record,op)
  delta += op['amount'] if kind=='heal' else -op['amount']
  found.append(kind)
 assert found.count(expected)==1 and len(set(found))==len(found),(record,'missing or duplicate feedback',found)
 assert event['after'][actor]['hp']==data['prepared'][actor]['hp']+delta,(record,'feedback amount')
 if expected=='heal':
  assert '吸血' in data['prepared'][actor]['buffs'] and event['hit'],(record,'unearned heal')
 else:
  assert ('尖刺' if expected=='counter' else '陷阱') in data['prepared'][1-actor]['buffs'],(record,'missing reaction buff')
  assert event['hit']==(expected=='counter'),(record,'wrong trap or counter result')


def check(record):
 data=json.loads(record.read_text('utf8'))
 events=[event for event in data['events'] if '_native_contact' in event]
 web_common=data.get('presentation_profile')=='web_common_candidate'
 passive=PASSIVE|{'001','002','003'} if web_common else PASSIVE|{'110','133'} if data.get('presentation_profile')=='web_remaining_candidate' else PASSIVE
 if data['id'] in {'000','002','003'}:
  assert web_common,(record,'expected the web common candidate')
  assert data['duration']==(3.1 if data['effective']==['003','003'] else 4),(record,'wrong common duration')
 owners=[(side,skill) for side,skill in enumerate(data['effective']) if skill in passive]
 for side,state in enumerate(data['prepared']):
  if '城墙' in state['buffs'] and data['effective'][side]!='041':
   owners.append((side,'041'))
   assert {'source':side,'id':'041','duration':0} in data['native_visuals'],(record,'wall must not override the new action')
 tracks=[(track['source'],track['id']) for track in data.get('native_visuals',[])]
 assert sorted(tracks)==sorted(owners) and (events or (data['id'] in passive and data['id'] in data['effective'])),(record,'native owners',owners,tracks)
 check_feedback(data,record)
 for event in events:
  assert '_ranged_contact' not in event and not event.get('_melee_managed'),f'Duplicate native event ownership: {record}'
 frames=data['frames']
 if data['id']=='031':
  assert data['effective']==['031','031'] and len(events)==2 and data['native_scene_count']==1,(record,'one shared disaster')
  assert data['terminal']['kind']=='result' and data['terminal']['phase']==3 and data['terminal']['end_visible'] and data['terminal']['winner']==-1,(record,'real draw result')
  assert frames[-1]['hp']==[0,0] and all(p[1]=='Idle' for p in frames[-1]['poses']),(record,'actual draw presentation')
 assert len(frames)==ceil(data['duration']*20-.00001)+1,record
 lead=data.get('lead',0)
 gains=data.get('gain_times',[.68+lead,.68+lead])
 before=[fighter['hp'] for fighter in data['before']]
 for i,frame in enumerate(frames):
  assert abs(frame['time']-(data['duration'] if i==len(frames)-1 else i/20))<.0001,(record,i,frame['time'])
  hp=before.copy()
  arrows=[state['arrows'] for state in data['prepared']]
  previous_arrows=arrows.copy()
  shields=[len(state['shields']) for state in data['prepared']]
  previous_shields=shields.copy()
  for side in range(2):
   if frame['time']+1e-5>=gains[side]:hp[side]+=data['prepared'][side]['hp']-before[side]
  previous=[fighter['hp'] for fighter in data['prepared']]
  for event in data['events']:
   after=[fighter['hp'] for fighter in event['after']]
   contact=lead+event.get('_native_contact',event.get('_melee_contact',event.get('_ranged_contact',event.get('_legacy_contact',.68))))
   if frame['time']+1e-5>=contact:
    for side in range(2):hp[side]+=after[side]-previous[side]
   previous=after
   arrow_after=[state['arrows'] for state in event['after']]
   if frame['time']+1e-5>=lead+event.get('_native_arrow_finish',contact-lead):
    arrows=[value+current-old for value,current,old in zip(arrows,arrow_after,previous_arrows)]
   previous_arrows=arrow_after
   shield_after=[len(state['shields']) for state in event['after']]
   if frame['time']+1e-5>=contact:
    shields=[value+current-old for value,current,old in zip(shields,shield_after,previous_shields)]
   previous_shields=shield_after
   if '_native_reaction' in event and frame['time'] < lead+event['_native_reaction']-.02 and (data['id']=='031' or event['target'] not in [e['source'] for e in events]):
    assert frame['poses'][event['target']][1] not in ['Hurt','Defeat'],f'Early reaction: {record} frame {i}'
  hp=[max(0,value) for value in hp]
  assert frame['hp']==hp,(record,i,frame['hp'],hp)
  if 'arrow_icons' in frame:
   assert frame['arrow_icons']==[max(0,min(8,value)) for value in arrows],(record,i,'arrow state shown before handoff',frame['arrow_icons'],arrows)
  if 'shield_slots' in frame:
   if i==len(frames)-1 and data['terminal']['kind']=='next_turn':
    shields=[count if '护盾保留' in state['buffs'] else 0 for count,state in zip(shields,data['post_reset'])]
   presented=[0 if pose[0]=='martial' else count for pose,count in zip(frame['poses'],shields)]
   assert frame['shield_slots']==presented,(record,i,'shield state replaced before actual contact',frame['shield_slots'],presented)
  for side,selected in enumerate(data['selected']):
   if selected in SPARTAN or selected in ['111','112','120','122','123','131','132','140','141','142']:
    assert frame['poses'][side][0]==('spartan' if selected in SPARTAN else 'ninja' if selected in ['111','131','142'] else 'martial'),(record,i,'costume')
   if selected=='122':
    start=data['frames'][0]['positions'][side][1]
    y=frame['positions'][side][1]
    assert y<=start+.001,(record,i,'flight fell below start')
    if frame['time']>=1.22:assert abs(start-y-150)<8,(record,i,'flight hover')
 assert all((record.parent/frame['image']).is_file() for frame in frames),record
 check_web_sources(data,record)
 for state in data.get('post_reset',[]):
  if data['id']=='041':
   assert state['wall_field']==('城墙' in state['buffs']) and state['wall_visible']==(state['wall_field'] and '-clean' not in record.stem),(record,'retained wall')
  if data['id']=='033':assert state['sword_field']==('无限' in state['buffs']) and state['sword_visible']==(state['sword_field'] and '-clean' not in record.stem),(record,'retained sword field')
  if 'location' in state:
   location='1' if '滞空' in state['buffs'] or '城墙' in state['buffs'] else '0'
   assert state['location']==location,(record,'next turn location')
   assert abs(state['position_y']-state['home_y']+(150 if location=='1' else 0))<.001,(record,'next turn height')
 print('NATIVE_CAPTURE_OK',record.name,len(frames),'frames, unique owner, HUD contact, costume, no early reaction')


if __name__=='__main__':
 parser=argparse.ArgumentParser();parser.add_argument('root',type=Path);args=parser.parse_args()
 records=sorted(args.root.glob('native*/*.json'))
 if not records:records=[args.root] if args.root.suffix=='.json' else []
 assert records,'No native capture records'
 for record in records:check(record)
