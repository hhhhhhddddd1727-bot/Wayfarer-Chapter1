"""One-time authored Chapter 1 content update; runtime reads the resulting JSON."""
import json
from pathlib import Path

r = Path(__file__).resolve().parents[1]
def read(name): return json.loads((r/'data'/name).read_text(encoding='utf-8'))
def write(name, value): (r/'data'/name).write_text(json.dumps(value,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
def step(kind,target,text,count=1): return dict(kind=kind,target=target,text=text,count=count)
def quest(id,title,description,objectives,rewards,**kw): return dict(id=id,title=title,description=description,objectives=objectives,rewards=rewards,**kw)

quests=read('quests.json')
titles=['An Unwelcome Arrival','Preparations','The Broken Road','Echoes in the Forest',"The Shrine’s Gate",'Guardian of the Windward Bell','Return to Fernhollow']
for q,title in zip(quests,titles): q['title']=title
quests[3]['description']='Discover what happened to the bellkeepers in the western woods.'
quests[4]['description']='Use the recovered promise to wake the shrine gate.'
quests[4]['objectives'][1]['text']='Restore the three vows at the shrine gate'
quests[3]['objectives'][-1]['text']='Ask Mira where the expedition went next'
quests[4:4]=[
 quest('watchtower','The Watchtower','Follow the expedition into the northern valley. Restore its signal to locate the lost seal.',[
 step('talk','rowan','Ask Rowan at the northern village lantern'),
 step('visit','tower_log','Follow the valley trail to the watchtower log'),
 step('visit','beacons','Align the three signal lenses with their carved arrows'),
 step('visit','tower_signal','Climb the watchtower and read the restored signal')],{'coin':20,'tonic':1}),
 quest('forgotten_seal','The Forgotten Seal','The tower points to a cave beneath the western ridge. Recover the bellkeepers’ last command.',[
 step('talk','nell','Speak with Nell beside the watchtower'),
 step('visit','seal_clue','Read the three murals in the western seal cave'),
 step('visit','seal_open','Restore the cave’s seasonal ward'),
 step('collect','oath_fragment','Recover Ilen’s oath from the opened reliquary'),
 step('talk','mira','Bring the oath back to Mira')],{'coin':25,'tonic':2})]
write('quests.json',quests)

write('side_quests.json',[
 quest('herbalist_remedy',"Herbalist’s Remedy",'Gather rare river blossoms and shaded ambercaps for Mira.',[
 step('collect','river_bloom','Gather three river blossoms beside Silverrun',3),
 step('collect','ambercap','Gather two ambercaps in the western shade',2),
 step('talk','mira','Deliver the ingredients to Mira')],{'coin':20,'tonic':3},giver='mira',unlock='welcome',consume={'river_bloom':3,'ambercap':2},offer='Silverrun’s blossoms soothe fever. Will you gather some, and two ambercaps from the shaded woods?'),
 quest('missing_hunter','The Missing Hunter','Follow Lark’s trail through the valley and bring news to Tamsin.',[
 step('visit','hunter_tracks','Inspect the broken arrow beside the valley trail'),
 step('visit','hunter_camp','Find Lark’s camp west of the watchtower'),
 step('defeat','hunter_ambush','Drive off the two creatures circling the camp',2),
 step('talk','lark','Speak with Lark at the rescued camp'),
 step('talk','tamsin','Bring Lark’s news back to Tamsin')],{'coin':30,'tonic':2},giver='tamsin',unlock='welcome',offer='Lark missed our meeting. A broken arrow marks his valley trail. Will you look for him?'),
 quest('broken_forge','The Broken Forge','Recover the forge’s lost bellows core and fresh ore from the seal cave.',[
 step('collect','iron_ore','Find three iron deposits around the western cave',3),
 step('collect','forge_core','Recover the bellows core from the expedition crate'),
 step('talk','bram','Deliver the core and ore to Bram')],{'coin':25,'forge_permit':1},giver='bram',unlock='road',consume={'iron_ore':2,'forge_core':1},offer='My bellows core went north with the expedition. Bring it back with three iron deposits and I can temper your blade.'),
 quest('lost_relic','The Lost Relic','Trace the bellkeepers’ moon-mark to a hidden woodland reliquary.',[
 step('visit','relic_rubbing','Inspect the moon-marked arch west of the cave trail'),
 step('visit','relic_pool','Find the moon’s reflection in the western glade'),
 step('collect','lost_relic','Open the reliquary beneath the leaning birch'),
 step('talk','nell','Return the silver bell to Nell')],{'coin':40,'tonic':2},giver='nell',unlock='echoes',consume={'lost_relic':1},offer='A moon-mark leads to a silver bell. Follow the shaded arch to a still pool; look beneath the leaning birch.')])

items=read('items.json')
for id,name,kind,desc in [
 ('river_bloom','Silverrun blossom','quest','A golden bloom from the riverbank. Mira needs three.'),
 ('ambercap','Ambercap','quest','A warm-colored mushroom found in shaded woodland.'),
 ('iron_ore','Iron ore','material','A forge material from exposed deposits and expedition supplies.'),
 ('forge_core','Bellows core','quest','The missing mechanism from Bram’s forge.'),
 ('forge_permit','Emberforge tempering','key','Bram’s forge is repaired. Weapon tempering is available.'),
 ('oath_fragment','Ilen’s oath','quest','The bellkeepers’ command: shelter, guidance, return.'),
 ('lost_relic','Moon-marked silver bell','quest','A forgotten bellkeeper relic. Nell can identify it.')]:
 items[id]=dict(name=name,kind=kind,description=desc)
write('items.json',items)

npcs=read('npcs.json')
new=[
 ('rowan','Rowan','Valley watchkeeper',[-3,-25],'6f906c','deba75','634e43',['The north trail continues beyond the old arch. The watchtower stands in the valley.']),
 ('tamsin','Tamsin','Hunter’s sister',[-4,7],'9e6d7b','7dbdae','725047',['Lark knows every trail. He should have returned before the bells fell silent.']),
 ('lark','Lark','Stranded hunter',[-28,-123],'658c72','c7ab78','64473a',['The creatures are gone. Thank you. Tell Tamsin I’m safe; I will follow when my ankle settles.']),
 ('nell','Nell','Bellkeeper scholar',[1,-107],'7c82b1','dcc69b','a86c50',['The cave lies west of here. Its murals show a year beginning with new leaves.']),
 ('oren','Oren','Silverrun fisher',[32,-92],'558fa4','d7a967','cbc1a5',['This is Silverrun. Golden blossoms grow along the western bank. The bridge crosses to my old fishing hut.']),
 ('kira','Kira','Village quartermaster',[7,5],'a8755a','afc88e','3c464e',['Waystones save your journey and restore health. Find the valley lantern before exploring the cave.']),
 ('renn','Renn','Caravan survivor',[-7,-2],'8e8070','9cc6cc','614635',['The caravan was abandoned beside the western camp. Something followed us from the valley.'])]
for id,name,role,at,tunic,scarf,hair,lines in new:
 npcs[id]=dict(name=name,role=role,tunic=tunic,scarf=scarf,hair=hair,lines=lines,quest_lines={},at=at)
npcs['rowan']['quest_lines']['watchtower:0']=['Ilen left a signal in the northern watchtower. Follow the valley trail past the old arch.','Read the watch log, align its three lenses, then climb the tower.']
npcs['nell']['quest_lines']['forgotten_seal:0']=['The restored signal marks the western cave. Read its seasonal murals; they show how the ward opens.']
npcs['mira']['quest_lines']['echoes:3']=['Ilen stayed to shelter us. Rowan knows the watchtower’s signal. Ask him at the northern lantern.']
npcs['mira']['quest_lines']['forgotten_seal:4']=['Shelter, guidance, return. Her command is intact. Take it to the three stones beside the old shrine gate.']
npcs['mira']['lines'][1]='Moonleaf grows by the northern village path. Silverrun blossoms grow beside the valley stream.'
write('npcs.json',npcs)

objects=[]
def obj(id,title,at,kind,body='',**kw): objects.append(dict(id=id,title=title,at=at,kind=kind,body=body,**kw))
obj('tower_log','Watchtower log',[-8,-96],'note','Three lenses follow the arrow carved at each foot. Align them, then read the signal above.',event='tower_log')
for i,(at,aim) in enumerate([([-13,-110],0),([5,-114],1),([13,-105],3)]):
 obj('beacon_%d'%i,'Signal lens %d'%(i+1),at,'beacon',index=i,aim=aim)
obj('tower_signal','Watchtower signal',[-4,-109],'signal','A silver beam marks the western cave. The seal waits beneath its three seasonal murals.',height=5.0)
obj('seal_clue','The seasonal murals',[-32,-142],'note','New leaves face the sunrise. Summer’s sun reaches south. Falling leaves face sunset. Turn the wards with the year.',event='seal_clue')
for i,(at,aim,symbol) in enumerate([([-37,-147],1,'Spring'),([-30,-152],2,'Summer'),([-24,-147],3,'Autumn')]):
 obj('season_%d'%i,symbol+' ward',at,'season',index=i,aim=aim)
obj('oath','Ilen’s reliquary',[-30,-158],'oath','Shelter the weak. Guide the lost. Welcome them home.',loot={'oath_fragment':1})
obj('hunter_tracks','Lark’s broken arrow',[-9,-87],'note','A broken arrow points northwest. Fresh boot tracks lead toward a low canvas shelter.',event='hunter_tracks')
obj('hunter_camp','Lark’s camp',[-24,-121],'note','The fire is cold. Two thorned creatures circle the shelter; Lark waits behind it.',event='hunter_camp')
obj('relic_rubbing','The moon-marked arch',[-19,-130],'note','A moon is carved above a west-facing branch. Follow the shaded trail to still water.',event='relic_rubbing')
obj('relic_pool','Stillwater glade',[-44,-104],'note','The pool reflects a leaning birch. A silver glint rests beneath its roots.',event='relic_pool')
obj('relic_cache','Birch reliquary',[-47,-110],'relic',loot={'lost_relic':1})
obj('forge_cache','Expedition bellows crate',[-23,-142],'treasure',loot={'forge_core':1,'iron_ore':2})
for id,at,loot in [('valley_supply',[-9,-78],{'tonic':2,'coin':8}),('bridge_cache',[36,-98],{'iron_ore':2,'coin':12}),('tower_cache',[10,-120],{'tonic':2,'coin':10}),('hunter_cache',[-32,-125],{'iron_ore':2,'coin':10}),('grove_cache',[-42,-91],{'tonic':2,'coin':12}),('cave_cache',[-16,-160],{'iron_ore':3,'coin':15}),('ridge_cache',[30,-137],{'tonic':2,'coin':15}),('stream_cache',[37,-160],{'iron_ore':2,'coin':15}),('arch_cache',[-16,-69],{'tonic':1,'coin':8}),('watch_cache',[18,-82],{'iron_ore':1,'coin':8})]:
 obj(id,'Bellkeeper supply cache',at,'treasure',loot=loot)
pickups=[dict(id='moonleaf_%d'%i,item='moonleaf',at=at) for i,at in enumerate([[3,-27],[6.8,-31],[.8,-35],[4.8,-40]])]
for item,ats in [('river_bloom',[[14,-80],[13,-86],[14,-93],[14,-99]]),('ambercap',[[-27,-86],[-32,-99],[-25,-108]]),('iron_ore',[[-35,-137],[-25,-143],[-34,-151]])]:
 for i,at in enumerate(ats): pickups.append(dict(id=item+'_'+str(i),item=item,at=at))
enemies=[dict(id='brambleling_%d'%i,type='brambleling',at=at,health=50,loot={'coin':2}) for i,at in enumerate([[5,-35],[0,-41],[7,-47]])]
for id,at,encounter in [('valley_0',[-5,-82],''),('valley_1',[5,-96],''),('tower_0',[9,-119],''),('hunter_0',[-22,-117],'hunter_ambush'),('hunter_1',[-32,-120],'hunter_ambush'),('cave_0',[-26,-136],'seal_guard'),('cave_1',[-25,-153],'seal_guard'),('river_0',[32,-132],''),('river_1',[34,-148],'')]:
 enemies.append(dict(id=id,type=('sentinel' if id.startswith('cave_') or id=='river_1' else 'brambleling' if id=='valley_0' else 'corrupted'),at=at,health=50,loot={'coin':4,'iron_ore':1},event=encounter))
paths=[[[0,-52],[0,-68],[-3,-84],[-4,-104],[-4,-110]],[[0,-80],[13,-86],[22,-92],[33,-92]], [[-4,-104],[-17,-111],[-23,-123],[-30,-138],[-30,-158]], [[-17,-111],[-31,-98],[-44,-104],[-47,-110]], [[-23,-123],[-28,-123]], [[-4,-110],[9,-119],[23,-137],[34,-153],[37,-160]]]
write('expansion.json',dict(objects=objects,pickups=pickups,enemies=enemies,paths=paths,checkpoints={'village':[3,8],'forest':[-5,-27],'shrine':[8,-54],'valley':[-12,-96],'cave':[-13,-136]},landmarks=[dict(id=id,name=name,at=at) for id,name,at in [('village','Fernhollow',[0,0]),('shrine','Windward Shrine',[0,-52]),('tower','Windward Watchtower',[-4,-109]),('cave','Seal Cave',[-30,-149]),('river','Silverrun',[22,-92]),('hunter','Hunter’s Camp',[-28,-123]),('glade','Stillwater Glade',[-44,-104])]]))
