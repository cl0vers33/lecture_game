import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 支持的语言：中文、英语、斯瓦希里语（坦桑尼亚/肯尼亚，一带一路国家）。
enum AppLanguage { zh, en, sw }

extension AppLanguageLabel on AppLanguage {
  String get label => switch (this) {
    AppLanguage.zh => '中文',
    AppLanguage.en => 'English',
    AppLanguage.sw => 'Kiswahili',
  };

  String get hint => switch (this) {
    AppLanguage.zh => '简体中文',
    AppLanguage.en => 'English',
    AppLanguage.sw => 'Kiswahili · Tanzania',
  };
}

class L10nController extends ValueNotifier<AppLanguage> {
  L10nController([super.value = AppLanguage.zh]);

  static const String _storageKey = 'app_language';

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final code = prefs.getString(_storageKey);
    if (code == null) return;
    value = AppLanguage.values.firstWhere(
      (language) => language.name == code,
      orElse: () => AppLanguage.zh,
    );
  }

  Future<void> select(AppLanguage language) async {
    if (value == language) return;
    value = language;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, language.name);
  }
}

final L10nController l10nController = L10nController();

/// 放在 MaterialApp 之上，语言变化时让所有依赖 [tr] 的组件重建。
class L10nScope extends InheritedNotifier<L10nController> {
  const L10nScope({
    super.key,
    required L10nController controller,
    required super.child,
  }) : super(notifier: controller);

  static L10nController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<L10nScope>();
    return scope?.notifier ?? l10nController;
  }
}

/// 以中文原文为 key 取当前语言文案；缺失时回退中文。
String tr(BuildContext context, String zh) {
  final language = L10nScope.of(context).value;
  if (language == AppLanguage.zh) return zh;
  return _table[language.name]?[zh] ?? zh;
}

/// 带简单占位符的文案：`trArgs(context, '第 {n} 层', {'n': '2'})`。
String trArgs(BuildContext context, String zh, Map<String, String> args) {
  var text = tr(context, zh);
  for (final entry in args.entries) {
    text = text.replaceAll('{${entry.key}}', entry.value);
  }
  return text;
}

const Map<String, Map<String, String>> _table = {
  'en': {
    // 首页
    '异能回响': 'URBAN ECHO',
    'URBAN ECHO　·　双摇杆弹幕肉鸽': 'URBAN ECHO  ·  TWIN-STICK BULLET ROGUELIKE',
    'v1.0 · 课程作业': 'v1.0 · COURSE PROJECT',
    '开始探索': 'START RUN',
    '随机地牢 · 永久死亡': 'RANDOM DUNGEON · PERMADEATH',
    '异能图鉴': 'CODEX',
    '异能者 / 道具 / 敌人': 'AGENTS / ITEMS / ENEMIES',
    '探索记录': 'RUN RECORDS',
    '最佳层数 · 通关次数': 'BEST FLOOR · CLEARS',
    '设置': 'SETTINGS',
    '音效 · 震动 · 说明': 'SOUND · HAPTICS · GUIDE',
    '还没有探索记录，去地牢里留下一段回响吧': 'No runs yet. Leave an echo in the dungeon.',
    '最深到达第 {n} 层': 'Best floor: {n}',
    '通关 {n} 次': '{n} clears',
    '本作为课程作业，纯属虚构；画面与音效均由代码生成，无版权素材。': 'A course project. All art and audio are generated in code; no copyrighted assets.',
    // 设置
    '音效': 'Sound',
    '合成音效：射击、受击、拾取': 'Synthesized SFX: shots, hits, pickups',
    '震动反馈': 'Haptics',
    '受击与爆炸时的触感': 'Feedback on hits and explosions',
    '语言 / LANGUAGE': 'LANGUAGE',
    '界面语言': 'Interface language',
    '玩法说明': 'HOW TO PLAY',
    '关于《异能回响》': 'ABOUT URBAN ECHO',
    '左半屏拖动 → 移动': 'Drag the left half to move',
    '右半屏拖动 → 瞄准并自动射击': 'Drag the right half to aim and auto-fire',
    '房间清空后，门才会打开': 'Doors open only after a room is cleared',
    '击杀敌人会掉落「回响」，最多携带 2 个': 'Enemies drop Echoes. Carry up to 2',
    '回响槽满时再吸收，会触发共鸣爆发': 'Absorbing with full slots triggers a Resonance Burst',
    '击杀充能，能量满后自动进入 6 秒异能超载':
        'Kills charge Overload; at full you transform for 6s',
    '注意监控摄像头：被持续照到会引来增援':
        'Beware cameras: staying in their cone calls reinforcements',
    '每层起始房可在黑市与急救站之间二选一':
        'Each floor starts with a Black Market / First Aid choice',
    '全流程共 5 层，越深敌人越强': 'Five floors total; enemies scale with depth',
    '第 4 层起敌人会携带护盾、迅捷、爆裂或再生词条': 'From floor 4, enemies may carry Shield, Swift, Volatile or Regen modifiers',
    'Boss 会蓄力声波、反射子弹、制造引力场':
        'Bosses charge sound waves, reflect bullets, and create gravity wells',
    '击败 Boss 后进入传送门，通往下一层':
        'Defeat the Boss and enter the portal to the next floor',
    '死亡即结束本局，成绩会写入探索记录':
        'Death ends the run; results are saved to your records',
    'Web 端可用 WASD 移动、方向键射击': 'On web: WASD to move, arrow keys to shoot',
    '一款使用 Flutter 从零实现的原创都市异能题材肉鸽游戏。随机地牢、道具构筑、双摇杆弹幕与三场 Boss 战均由代码绘制与合成，不使用任何外部美术或音频素材。': 'An original urban-powers roguelike built from scratch in Flutter. Dungeons, item builds, twin-stick bullet patterns and boss fights are drawn and synthesized in code, with no external art or audio assets.',
    '免责声明：本作仅用于课程学习与演示，剧情、角色与组织均为虚构，如有雷同纯属巧合。': 'Disclaimer: this project is for coursework and demo only. Story, characters and factions are fictional.',
    'Flutter · 课程期末作业 · v1.0': 'Flutter · Course Project · v1.0',
    // 选人 / 难度
    '选择异能者': 'CHOOSE AN AGENT',
    '进入地牢': 'ENTER THE DUNGEON',
    '生命': 'HP',
    '伤害': 'DAMAGE',
    '射速': 'FIRE RATE',
    '移速': 'SPEED',
    '被动': 'PASSIVE',
    '初始道具': 'STARTING ITEM',
    '难度': 'DIFFICULTY',
    '标准': 'STANDARD',
    '困难': 'HARD',
    '噩梦': 'NIGHTMARE',
    '敌人较弱，适合熟悉操作与机制。': 'Weaker enemies. Good for learning the controls.',
    '敌人更硬更快，每房多 1 个敌人，层间只回 1 点。': 'Tougher, faster enemies; +1 enemy per room; heal only 1 between floors.',
    '敌人极强，每房多 2 个敌人，精英怪更常见。':
        'Brutal enemies; +2 enemies per room; elites are common.',
    // 游戏 HUD / 暂停
    '安全屋': 'SAFE ROOM',
    '交战区': 'COMBAT',
    '补给站': 'SHOP',
    '宝箱房': 'TREASURE',
    'BOSS': 'BOSS',
    '第 {n} 层 · {room}': 'FLOOR {n} · {room}',
    '超载': 'OVERLOAD',
    '暂停': 'PAUSE',
    '继续游戏': 'RESUME',
    '返回首页': 'HOME',
    '操作提示': 'CONTROLS',
    '左半屏移动': 'Left half: move',
    '右半屏瞄准并射击': 'Right half: aim & fire',
    '清空房间后门会打开': 'Clear the room to open the doors',
    // 结算
    '任务完成': 'RUN COMPLETE',
    '信号中断': 'SIGNAL LOST',
    '你活着走出了归零塔顶。': 'You walked out of the Zero Tower alive.',
    '回响归零，下一次会更好。': 'The echo resets. Try again.',
    '到达层数': 'FLOOR REACHED',
    '清空房间': 'ROOMS CLEARED',
    '击杀总数': 'KILLS',
    '拾取金币': 'COINS',
    '受到攻击': 'HITS TAKEN',
    '存活时间': 'TIME',
    '本局道具': 'ITEMS THIS RUN',
    '这一局没有拾取任何道具。': 'No items collected this run.',
    '再来一局': 'RUN AGAIN',
    '重新进入随机地牢': 'Enter a new random dungeon',
    '第 {n} 层': 'Floor {n}',
    // 图鉴 / 记录
    '异能者': 'AGENTS',
    '道具': 'ITEMS',
    '敌人': 'ENEMIES',
    '共 {n} 件': '{n} entries',
    '可获得道具': 'ITEMS',
    '暂无记录': 'No records yet.',
    '最佳': 'BEST',
    '胜': 'WIN',
    '负': 'LOSS',
    // 选人补充
    '上一个角色': 'PREVIOUS AGENT',
    '下一个角色': 'NEXT AGENT',
    '随机房间 · 永久死亡': 'Random rooms · Permadeath',
    '了解回响': 'Learn the Echo',
    '正式探索': 'True Run',
    '归零将至': 'Zero Approaches',
    '被动 · {name}': 'PASSIVE · {name}',
    '初始道具 · {name}': 'STARTING ITEM · {name}',
    '×{n} 弹': '×{n} shots',
    '单发': 'Single',
    // 游戏补充
    '左半屏拖动移动 · 右半屏拖动射击　（WASD 移动 / 方向键射击）':
        'Drag left to move · drag right to fire　(WASD move / arrows fire)',
    '超载!': 'OVERLOAD!',
    '第 {n} 层 · 已清空 {m} 个房间': 'FLOOR {n} · {m} rooms cleared',
    '击杀': 'Kills',
    '金币': 'Coins',
    '继续探索': 'KEEP GOING',
    '重新开始': 'RESTART',
    '放弃并返回': 'ABANDON & LEAVE',
    // 结算补充
    '次': 'times',
    // 图鉴补充
    '可操作异能者': 'PLAYABLE AGENTS',
    '普通敌人': 'REGULAR ENEMIES',
    '稀有': 'RARE',
    '普通': 'COMMON',
    '初始 · {name}': 'START · {name}',
    // 记录补充
    '清空记录': 'Clear records',
    '加载失败：{error}': 'Failed to load: {error}',
    '清空全部记录？': 'Clear all records?',
    '此操作不可撤销。': 'This cannot be undone.',
    '取消': 'Cancel',
    '清空': 'Clear',
    '还没有探索记录': 'No records yet',
    '进入地牢，留下你的第一段回响。': 'Enter the dungeon and leave your first echo.',
    '去探索': 'GO EXPLORE',
    '总场次': 'RUNS',
    '通关': 'CLEARS',
    '最佳层': 'BEST FLOOR',
    '总击杀': 'KILLS',
    '最近记录': 'RECENT RUNS',
    '最多保留 30 条': 'Keeps up to 30',
    '未知异能者': 'Unknown Agent',
    '止步第 {n} 层': 'Stopped at floor {n}',
    '层': 'FLOOR',
    '房间': 'ROOMS',
    '用时': 'TIME',
    // 启动页
    '双摇杆 · 弹幕 · 肉鸽': 'TWIN-STICK · BULLETS · ROGUELIKE',
    '点击任意位置进入': 'Tap anywhere to enter',
    // 评级
    '完美回响': 'Perfect Echo',
    '优秀的异能者': 'Skilled Agent',
    '还在适应': 'Still Adapting',
    '刚刚开始': 'Just Beginning',
  },
  'sw': {
    '异能回响': 'MILIO YA JIJI',
    'URBAN ECHO　·　双摇杆弹幕肉鸽': 'MILIO YA JIJI  ·  ROGUELIKE YA MIGUU MIWILI',
    'v1.0 · 课程作业': 'v1.0 · KAZI YA KOZI',
    '开始探索': 'ANZA SAFARI',
    '随机地牢 · 永久死亡': 'GEREZA NASWA · KIFO CHA KUDUMU',
    '异能图鉴': 'KATALOGI',
    '异能者 / 道具 / 敌人': 'MASHUJAA / VITU / MAADUI',
    '探索记录': 'REKODI ZA SAFARI',
    '最佳层数 · 通关次数': 'SAKAFU BORA · USHINDI',
    '设置': 'MIPANGILIO',
    '音效 · 震动 · 说明': 'SAUTI · MTETEMEKO · MWONGOZO',
    '还没有探索记录，去地牢里留下一段回响吧': 'Hakuna rekodi bado. Acha milio kwenye gereza.',
    '最深到达第 {n} 层': 'Sakafu bora: {n}',
    '通关 {n} 次': 'Ushindi {n}',
    '本作为课程作业，纯属虚构；画面与音效均由代码生成，无版权素材。': 'Mradi wa kozi. Picha na sauti zimetengenezwa kwa msimbo; hakuna nyenzo za hakimiliki.',
    '音效': 'Sauti',
    '合成音效：射击、受击、拾取': 'Sauti za risasi, mapigo na vitu',
    '震动反馈': 'Mtetemeko',
    '受击与爆炸时的触感': 'Mtetemeko unapopigwa au mlipuko',
    '语言 / LANGUAGE': 'LUGHA',
    '界面语言': 'Lugha ya kiolesura',
    '玩法说明': 'JINSI YA KUCHEZA',
    '关于《异能回响》': 'KUHUSU MILIO YA JIJI',
    '左半屏拖动 → 移动': 'Buruta nusu ya kushoto kusonga',
    '右半屏拖动 → 瞄准并自动射击': 'Buruta nusu ya kulia kulenga na kupiga',
    '房间清空后，门才会打开': 'Milango hufunguka baada ya chumba kusafishwa',
    '击杀敌人会掉落「回响」，最多携带 2 个': 'Maadui huacha Milio. Beba hadi 2',
    '回响槽满时再吸收，会触发共鸣爆发': 'Kuchukua milio ukiwa umejaa husababisha mlipuko',
    '击杀充能，能量满后自动进入 6 秒异能超载':
        'Mauaji huongeza nishati; ikijaa unaboresha kwa sekunde 6',
    '注意监控摄像头：被持续照到会引来增援':
        'Angalia kamera: kubaki kwenye mwanga wake huleta msaada',
    '每层起始房可在黑市与急救站之间二选一':
        'Kila sakafu huanza na chaguo la soko au huduma ya kwanza',
    '全流程共 5 层，越深敌人越强': 'Sakafu 5 kwa jumla; maadui huongezeka kwa kina',
    '第 4 层起敌人会携带护盾、迅捷、爆裂或再生词条': 'Kuanzia sakafu 4, maadui wanaweza kuwa na Ngao, Mwendo, Mlipuko au Uponyaji',
    'Boss 会蓄力声波、反射子弹、制造引力场':
        'Mabosi huchaji mawimbi, hurudisha risasi na kutengeneza mvuto',
    '击败 Boss 后进入传送门，通往下一层':
        'Shinda Boss kisha ingia lango la sakafu inayofuata',
    '死亡即结束本局，成绩会写入探索记录': 'Kifo humaliza safari; matokeo huhifadhiwa',
    'Web 端可用 WASD 移动、方向键射击':
        'Kwenye wavuti: WASD kusonga, vitufe vya mwelekeo kupiga',
    '一款使用 Flutter 从零实现的原创都市异能题材肉鸽游戏。随机地牢、道具构筑、双摇杆弹幕与三场 Boss 战均由代码绘制与合成，不使用任何外部美术或音频素材。': 'Mchezo halisi wa roguelike wa jiji uliotengenezwa kwa Flutter. Gereza naswa, silaha, risasi na mapigano ya mabosi yote yamechorwa kwa msimbo.',
    '免责声明：本作仅用于课程学习与演示，剧情、角色与组织均为虚构，如有雷同纯属巧合。': 'Tahadhari: mchezo huu ni wa kozi na maonyesho. Hadithi na wahusika ni za kubuni.',
    'Flutter · 课程期末作业 · v1.0': 'Flutter · Kazi ya Kozi · v1.0',
    '选择异能者': 'CHAGUA SHUJAA',
    '进入地牢': 'INGIA GEREZANI',
    '生命': 'MAISHA',
    '伤害': 'MADHARA',
    '射速': 'KASI YA RISASI',
    '移速': 'KASI',
    '被动': 'UWEZO',
    '初始道具': 'KITU CHA KUANZIA',
    '难度': 'UGUMU',
    '标准': 'KAWAIDA',
    '困难': 'NGUMU',
    '噩梦': 'JINAMIZI',
    '敌人较弱，适合熟悉操作与机制。': 'Maadui ni dhaifu. Nzuri kwa kujifunza udhibiti.',
    '敌人更硬更快，每房多 1 个敌人，层间只回 1 点。': 'Maadui wagumu na haraka; adui +1 kwa chumba; uponyaji 1 kati ya sakafu.',
    '敌人极强，每房多 2 个敌人，精英怪更常见。':
        'Maadui hatari; adui +2 kwa chumba; wakubwa ni wa kawaida.',
    '安全屋': 'CHUMBA SALAMA',
    '交战区': 'MAPIGANO',
    '补给站': 'DUKA',
    '宝箱房': 'HAZINA',
    'BOSS': 'BOSS',
    '第 {n} 层 · {room}': 'SAKAFU {n} · {room}',
    '超载': 'NISHATI',
    '暂停': 'SIMAMISHA',
    '继续游戏': 'ENDELEA',
    '返回首页': 'NYUMBANI',
    '操作提示': 'UDHIBITI',
    '左半屏移动': 'Kushoto: kusonga',
    '右半屏瞄准并射击': 'Kulia: kulenga na kupiga',
    '清空房间后门会打开': 'Safisha chumba kufungua milango',
    '任务完成': 'SAFARI IMEKAMILIKA',
    '信号中断': 'ISHARA IMEPOTEA',
    '你活着走出了归零塔顶。': 'Umetoka kwenye Mnara wa Sifuri ukiwa hai.',
    '回响归零，下一次会更好。': 'Milio imerudi sifuri. Jaribu tena.',
    '到达层数': 'SAKAFU',
    '清空房间': 'VYUMBA VIMESAFISHWA',
    '击杀总数': 'MAUAJI',
    '拾取金币': 'SARAFU',
    '受到攻击': 'MIGUSO',
    '存活时间': 'MUDA',
    '本局道具': 'VITU VYA SAFARI',
    '这一局没有拾取任何道具。': 'Hakuna kitu kilichochukuliwa.',
    '再来一局': 'CHEZA TENA',
    '重新进入随机地牢': 'Ingia gereza naswa jipya',
    '第 {n} 层': 'Sakafu {n}',
    '异能者': 'MASHUJAA',
    '道具': 'VITU',
    '敌人': 'MAADUI',
    '共 {n} 件': 'Vitu {n}',
    '可获得道具': 'VITU',
    '暂无记录': 'Hakuna rekodi bado.',
    '最佳': 'BORA',
    '胜': 'USHINDI',
    '负': 'KUSHINDWA',
    '上一个角色': 'SHUJAA ALIYEPITA',
    '下一个角色': 'SHUJAA ANAYEFUATA',
    '随机房间 · 永久死亡': 'Vyumba naswa · Kifo cha kudumu',
    '了解回响': 'Jifunze Milio',
    '正式探索': 'Safari Halisi',
    '归零将至': 'Sifuri Inakuja',
    '被动 · {name}': 'UWEZO · {name}',
    '初始道具 · {name}': 'KITU CHA KUANZIA · {name}',
    '×{n} 弹': '×{n} risasi',
    '单发': 'Mmoja',
    '左半屏拖动移动 · 右半屏拖动射击　（WASD 移动 / 方向键射击）': 'Buruta kushoto kusonga · buruta kulia kupiga　(WASD kusonga / vitufe kupiga)',
    '超载!': 'NISHATI!',
    '第 {n} 层 · 已清空 {m} 个房间': 'SAKAFU {n} · vyumba {m} vimesafishwa',
    '击杀': 'Mauaji',
    '金币': 'Sarafu',
    '继续探索': 'ENDELEA',
    '重新开始': 'ANZA UPYA',
    '放弃并返回': 'Achana na Ondoka',
    '次': 'mara',
    '可操作异能者': 'MASHUJAA WANAOCHEZWA',
    '普通敌人': 'MAADUI WA KAWAIDA',
    '稀有': 'ADIMU',
    '普通': 'KAWAIDA',
    '初始 · {name}': 'ANZA · {name}',
    '清空记录': 'Futa rekodi',
    '加载失败：{error}': 'Imeshindwa kupakia: {error}',
    '清空全部记录？': 'Futa rekodi zote?',
    '此操作不可撤销。': 'Haiwezi kutenduliwa.',
    '取消': 'Ghairi',
    '清空': 'Futa',
    '还没有探索记录': 'Hakuna rekodi bado',
    '进入地牢，留下你的第一段回响。': 'Ingia gerezani uache milio yako ya kwanza.',
    '去探索': 'NENDA SAFARINI',
    '总场次': 'SAFARI',
    '通关': 'USHINDI',
    '最佳层': 'SAKAFU BORA',
    '总击杀': 'MAUAJI',
    '最近记录': 'REKODI ZA KARIBUNI',
    '最多保留 30 条': 'Huhifadhi hadi 30',
    '未知异能者': 'Shujaa Asiyefahamika',
    '止步第 {n} 层': 'Alifika sakafu {n}',
    '层': 'SAKAFU',
    '房间': 'VYUMBA',
    '用时': 'MUDA',
    '双摇杆 · 弹幕 · 肉鸽': 'MIGUU MIWILI · RISASI · ROGUELIKE',
    '点击任意位置进入': 'Gusa popote kuingia',
    '完美回响': 'Milio Kamili',
    '优秀的异能者': 'Shujaa Mahiri',
    '还在适应': 'Bado Anajifunza',
    '刚刚开始': 'Mwanzo Tu',
  },
};
