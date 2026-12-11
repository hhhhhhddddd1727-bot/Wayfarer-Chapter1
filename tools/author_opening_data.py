"""Author data for the 180-second in-engine opening; preserves localization catalog."""
from pathlib import Path
import json
root=Path(__file__).resolve().parents[1]
shots=[
('capital',0,14,[70,43,86],[39,27,59],[0,17,-25],[0,18,-31],55),
('bridge',14,26,[18,6,41],[7,5,26],[0,4,4],[0,5,-10],49),
('network',26,37,[12,7,8],[5,4,5],[0,3,0],[0,3,0],48),
('heartfire',37,49,[9,9,16],[7,8,10],[0,7,-8],[0,7,-8],48),
('research',49,62,[6,3,5],[2,2.9,2],[0,1.8,-1],[-2,1.7,-2],48),
('ritual',62,77,[12,8,16],[7,5,10],[0,5,-8],[0,6,-8],49),
('farewell',77,90,[6.6,2.4,5.8],[6.2,2.1,5.1],[4.95,1.3,3],[4.95,1.3,3],40),
('interruption',90,98,[6,3.2,5],[2,3,1],[2,1.7,-2],[0,5,-8],50),
('rupture',98,107,[8,5,12],[6,7,19],[0,6,-8],[0,7,-8],56),
('silence',107,113,[70,40,85],[76,44,92],[0,14,-25],[0,8,-25],56),
('years',113,127,[54,26,60],[34,17,38],[0,7,-15],[0,7,-15],52),
('memories',127,139,[7,3.5,9],[4,2.8,6],[0,2.5,0],[0,2.5,0],46),
('hollow',139,151,[7,3,12],[4,2.4,7],[0,1.8,0],[0,1.8,0],49),
('traveler',151,163,[4,4.5,34],[5,3.5,22],[0,2.4,26],[0,1.9,15],48),
('pendant',163,173,[1.9,1.6,11.2],[1.4,1.5,11.7],[0,1.15,14],[0,1.15,14],42),
('title',173,180,[22,13,29],[25,15,34],[0,2,-7],[0,2,-7],52)]
cues=[
(3,10,'kingdom','Once, all the roads of Aetherfall led to Valedorn.','曾经，艾瑟陨境的每一条道路，都通向瓦勒多恩。'),
(27,35,'stones','Its Waystones kept the darkness beyond our doors.','路石守护着家园，将黑暗挡在门外。'),
(39,47,'fire','Beneath the crown, the Heartfire held a light for every life. Even those we had lost.','王冠之下，心火为每一个生命留着光。也为那些逝去的人。'),
(51,59,'failing','But even an eternal flame can falter.','然而，永恒的火焰也会衰弱。'),
(65,74,'ritual','King Aldric trusted his scholar, Lord Vaelen, to bind the fading light to a living soul.','奥德里克国王相信学者维伦能将衰弱的光，与一个活着的灵魂相连。'),
(81,89,'queen','Whatever happens... remember that you are loved.','无论发生什么……记住，有人爱着你。'),
(110.6,118.5,'night','For one night, no voice. By morning, no capital. Only the Silence.','那一夜，无人能发出声音。天亮时，王都已消失。只留下寂静。'),
(119,127,'years','One hundred and twenty years. A kingdom gone. A world learning to forget.','一百二十年。王国消失了，世界渐渐学会遗忘。'),
(130,137,'echoes','The stones grew dim. The echoes lost their names.','路石的光越来越暗，记忆的回声失去了名字。'),
(141,149,'creatures','And from the Hollow, something found its way through.','而虚境中的某种存在，终于找到了通路。'),
(154,162,'arrival','At the edge of Windward Forest, a traveler came to Fernhollow. With no memory of home.','风境森林边缘，一位旅人来到了蕨谷。却已不记得故乡。'),
(165,172,'whisper','When the last light fades, follow the road home.','当最后的光熄灭，沿着路回家。')]
content={'length':180.0,'silence':[107.4,110.4], 'shots':[], 'cues':[]}
for name,start,end,a,b,c,d,fov in shots:
 content['shots'].append(dict(id=name,start=start,end=end,camera_from=a,camera_to=b,target_from=c,target_to=d,fov=fov))
for start,end,name,en,zh in cues:
 key='grand.'+name
 content['cues'].append(dict(id=name,start=start,end=end,key=key,voice_en='res://assets/audio/cinematic/'+name+'-en.wav',voice_zh_CN='res://assets/audio/cinematic/'+name+'-zh_CN.wav'))
for locale,index in [('en',3),('zh_CN',4)]:
 path=root/'data/locales'/f'{locale}.json'
 messages=json.loads(path.read_text(encoding='utf-8'))
 for cue in cues: messages['grand.'+cue[2]]=cue[index]
 messages['grand.skip']='Skip cinematic' if locale=='en' else '跳过动画'
 messages['grand.night_card']='THE NIGHT OF SILENCE' if locale=='en' else '寂静之夜'
 messages.update({'grand.subtitle':'The Last Light of Aetherfall' if locale=='en' else '艾瑟陨境的最后之光','grand.time_card':'120 YEARS LATER' if locale=='en' else '一百二十年后','grand.replay':'Replay opening cinematic' if locale=='en' else '重看开场动画','grand.return':'Returning to gallery...' if locale=='en' else '正在返回影片菜单……','grand.gallery':'CINEMATICS' if locale=='en' else '影片'})
 path.write_text(json.dumps(messages,ensure_ascii=False,indent=2)+'\n',encoding='utf-8')
(root/'data/opening.json').write_text(json.dumps(content,indent=2)+'\n',encoding='utf-8')
