import 'dart:convert';

/// A null query never needs a storage read. Sensitivity is not supplied by the stored data.
enum MemoryTopic {
  git,
  build,
  writing,
  python,
  healthFoot,
  healthDiet,
  healthCondition;

  bool get sensitive => switch (this) {
    healthFoot || healthDiet || healthCondition => true,
    git || build || writing || python => false,
  };
}

/// A complete canonical fact, or a hold (null text) that suppresses the previous revision of this key.
final class MemoryUpdate {
  const MemoryUpdate({required this.topic, required this.key, required this.kind, required this.text});

  final MemoryTopic topic;
  final String key;
  final String kind;
  final String? text;

  bool get sensitive => topic.sensitive;
}

/// Only closed-vocabulary facts may cross the storage boundary, in either direction.
bool isValidMemoryUpdate(MemoryUpdate value) {
  final rule = _rules[value.key];
  return rule != null &&
      rule.topic == value.topic &&
      rule.kind == value.kind &&
      (value.text == null || rule.assertions.containsKey(value.text));
}

final class _Rule {
  _Rule(this.topic, this.kind, String subject, String intent, Map<String, String> statements)
    : subject = RegExp(subject),
      intent = RegExp(intent),
      assertions = statements.map((fact, pattern) => MapEntry(fact, RegExp('^(?:$pattern)\$')));

  final MemoryTopic topic;
  final String kind;
  final RegExp subject;
  final RegExp intent;
  final Map<String, RegExp> assertions;
}

const _durable = r'(?:(?:本|这个|当前)(?:项目|仓库),?)?(?:以后|今后|从现在(?:开始|起)|默认|固定|一直),?(?:都|请|一律)?';
const _commit = r'(?:git ?commit|commit|提交)(?:消息|信息|标题|说明|格式|规范|文案)?(?:的?格式)?';
const _style =
    '$_durable$_commit'
    r'(?:请|都|统一|默认)?(?:用|是|为|使用|改成|改用|写成|采用|按|:)?'
    r'(?:英文前缀(?:[+,]|加|和|后接|:)?中文(?:摘要|说明|描述|标题)|(?:type|英文):中文(?:摘要|说明|描述)?|a:b(?:的?格式)?,?a(?:是|用)英文,?b(?:是|用)中文)(?:的?格式)?';
const _noScope = r',?(?:不要|不用|不|别)(?:再)?(?:加|带|写|补|加上)(?:\(android\)|android|平台作用域)';
const _response = r'(?:(?:以后|今后|默认)(?:请)?|我(?:更)?(?:喜欢|偏好))(?:你)?(?:回复|回答|答复)(?:请|要|都|尽量|保持)?';
const _python = _durable + r'(?:写)?python(?:项目|环境|代码|依赖|包管理)?(?:都|默认|统一)?(?:用|使用|改用|改成|采用)';
const _build = _durable + r'(?:打包|打(?:的)?包|构建|生成安装包)(?:都|默认|只)?(?:用|要|出|打|使用|改用|改成|采用|为)?';
const _runCommit =
    r'^(?:git )?commit(?: (?:the )?(?:code|changes))?$'
    r'|(?:交|做|打|创建|执行|提)(?:一?个)?(?:git ?)?commit\b'
    r'|(?:^|帮我|请|先|再|并|然后|顺手|直接|现在|代码|改动|修改|更改|变更|项目|仓库|[, ])提交(?:代码|改动|更改|变更|到(?:github|仓库|远程)|上去|一下|吧|$)'
    r'|\b(?:create|make|do|run|prepare) (?:a |the )?(?:git )?commit\b';
const _push =
    r'推送(?:代码|改动|提交)|推(?:送)?(?:到|至|上)(?:github|远端|远程|仓库|origin)|推一下(?:代码|commit)|\b(?:git push|push (?:the )?(?:commit|changes|to|code))\b';
const _message =
    r'(?:写|拟|草拟|生成|起草)(?:一?个|一?条|下|一下)?(?:git ?)?(?:提交|commit)(?:标题|信息|消息|说明|文案)|\bcommit (?:message|title|subject)\b';

_Rule _condition(MemoryTopic topic, String name, String en, {String? subject, String? alsoReported}) {
  final target = '(?:${subject ?? name}|$en)';
  final extra = alsoReported == null ? '' : '|$alsoReported';
  return _Rule(
    topic,
    'selfReport',
    target,
    '(?:^(?:你)?(?:还)?记得我(?:的|之前|以前|上次|曾经)?(?:说过|说|提过|提到过|提到|有|得过)?(?:的|我的|我有|我得过)?'
        '|^我(?:的)?(?:上次|之前|以前|曾经|过去)(?:和你|跟你|向你)?(?:说过|说|提过|提到过|提到|聊过|告诉过你)?(?:的|我的|我有|我)?|^我的(?=.{1,18}还记得吗))'
        '$target(?:的)?(?:问题|情况|病史|症状)?(?:是什么|怎么样了|怎么了|说了什么|还记得吗|你还记得吗|有过吗|吗|是什么情况|是怎么回事|是怎么了|说过什么)'
        r'[?？]?$|^(?:what did i (?:say|tell you) about (?:my )?|do you remember my )'
        '$target'
        r'\??$',
    {
      '用户曾自述有$name，未核实，不代表当前病情。':
          '(?:我(?:之前|以前|曾经|曾|已经)?(?:有过|有|得过|得了|患有|确诊为|确诊了|确诊过|是)$name'
          '|i (?:have|had|was diagnosed with) $en$extra)',
    },
  );
}

// Match the entire assertion, including its exceptions. No captured text is ever persisted.
final _rules = <String, _Rule>{
  'pushPolicy': _Rule(
    MemoryTopic.git,
    'restriction',
    r'推送(?:代码|改动|提交|github|远|[,。]|$)|推(?:送)?(?:到|至|上)(?:github|远端|远程|仓库|origin)|\bpush\b|只提交|只commit|推送策略',
    '$_runCommit|$_push',
    {
      '只在本地提交，不推送到远端。':
          '$_durable'
          r'(?:(?:仅|只)(?:在)?(?:本地)?(?:提交|commit)(?:代码)?,?)?(?:不要|不|禁止|别)(?:再|自动)?(?:推送|推|push)(?:代码)?(?:到|至)?(?:远端|远程|github)?'
          r'|(?:always )?commit locally(?:,| )(?:never|do not) push(?: to github)?|never push(?: to github)?',
    },
  ),
  'commitStyle': _Rule(
    MemoryTopic.git,
    'convention',
    r'(?:提交|commit)(?:的?格式|消息|标题|信息|说明|规范|文案|前缀|.{0,6}(?:中文|英文|作用域|android))|commit (?:message|title|format|style)',
    '$_runCommit|$_message|提交(?:格式|规范|标题)|commit格式',
    {
      '提交标题使用英文前缀加中文摘要。': _style,
      '提交标题使用英文前缀加中文摘要，不加 (android) 作用域。': _style + _noScope,
      '提交标题使用中文。': _durable + _commit + r'(?:都|统一)?(?:用|为|改成|改用|写成|使用)(?:全|纯)?中文',
      '提交标题使用英文。': _durable + _commit + r'(?:都|统一)?(?:用|为|改成|改用|写成|使用)(?:全|纯)?英文',
    },
  ),
  'buildVariant': _Rule(
    MemoryTopic.build,
    'decision',
    r'打包(?:都|用|默认|只|改|使|为|出|要|格式|版本|规则)|构建(?:都|用|改|使|为|出|只|要|版本|规则)|安装包版本|build variant|build (?:a )?(?:release|debug) apk',
    r'打(?:一?个|一下)?(?:发布|测试|调试|release|debug)?包(?:脚本|安装包|应用|apk|我|测试|看看|一下|吧|$)|构建(?:安装包|apk|应用|脚本)|\b(?:build|package) (?:the |a |an )?(?:android|apk|app|release)\b',
    {
      '默认构建 Release 安装包。': _build + r'(?:发布版?|发行版|release)(?:包|apk)?|always build (?:a )?release apk',
      '默认构建 Debug 安装包。': _build + r'(?:调试版?|debug)(?:包|apk)?|always build (?:a )?debug apk',
    },
  ),
  'verbosity': _Rule(
    MemoryTopic.writing,
    'preference',
    r'回复|回答|答复|replies|answers',
    r'(?:写|起草|撰写|润色|改写|修改|拟)(?:一?封|一?篇|一?条|一?份|个|一下|下|这封|这篇|这条)?(?:回复|答复|报告|邮件|文章|文案|说明|简介|总结)|\b(?:draft|write|rewrite) (?:a |an |the )?(?:reply|email|report)\b',
    {
      '用户偏好简短回复。': _response + r'(?:简短|简洁|精简|短)(?:一?点|一些)?|我(?:更)?(?:喜欢|偏好)(?:简短|简洁|精简)的?(?:回复|回答|答复)|i prefer (?:short|concise|brief) (?:answers|replies)',
      '用户偏好详细回复。':
          _response +
          r'(?:详细|具体|详尽)(?:一?点|一些)?|我(?:更)?(?:喜欢|偏好)(?:详细|详尽)的?(?:回复|回答|答复)|i prefer detailed (?:answers|replies)',
    },
  ),
  'pythonPackages': _Rule(
    MemoryTopic.python,
    'preference',
    r'python(?:项目|环境)?(?:依赖|包管理|虚拟环境|.{0,6}(?:uv|poetry|pip|conda|pipenv|pdm)\b)|python dependencies|python package manager',
    r'安装依赖|装依赖|管理依赖|安装包|依赖管理|管理包|包管理|虚拟环境|(?:创建|配置|搭建|初始化)(?:一个)?python(?:项目|环境)|\b(?:install|manage|add) (?:python )?(?:packages|dependencies)|\bvirtual environment\b',
    {
      for (final tool in ['uv', 'poetry', 'pip'])
        'Python 依赖管理偏好使用 $tool。': '$_python$tool(?:管理依赖|管理包|安装依赖)?|always use $tool for python dependencies',
    },
  ),
  'footHistory': _condition(
    MemoryTopic.healthFoot,
    '甲沟炎',
    'paronychia',
    subject: '甲沟炎|脚趾|趾甲|toe',
    alsoReported: r'我的?脚趾(?:患有|有过|得过|得了)甲沟炎',
  ),
  'dietHistory': _condition(
    MemoryTopic.healthDiet,
    '乳糖不耐受',
    'lactose intolerance',
    subject: '乳糖不耐受|乳糖不耐',
    alsoReported: r'我乳糖不耐受|i am lactose intolerant',
  ),
  'asthmaHistory': _condition(MemoryTopic.healthCondition, '哮喘', 'asthma'),
  'migraineHistory': _condition(MemoryTopic.healthCondition, '偏头痛', 'migraine'),
  'rhinitisHistory': _condition(MemoryTopic.healthCondition, '过敏性鼻炎', 'allergic rhinitis'),
};

// The engine reserves the remaining 384 bytes for its transient context wrapper.
const _maxContextBytes = 640;
const _maxContextItems = 4;
const _maxMessageLength = 1024;
final _unsafe = RegExp(
  r'[\x00-\x1f\x7f<>@\x60{}=\[\]“”「」『』"\u200b-\u200f\u2028-\u202e\u2066-\u2069]|'
  r'\d{4,}|https?://|www\.|密码|口令|密钥|验证码|住址|邮箱|身份证|手机号|sk-|ghp_|github_pat_|'
  r'\b(?:otp|auth(?:orization)?|bearer|password|passcode|api[ _-]?key|secret|token)\b',
);
final _privateSource = RegExp(
  r'^(?:示例|例子|例如|假设|假如|如果|比如|翻译|请翻译|用户|他说|她说|这次|今天|临时|\x27|if\b|suppose\b|translate\b|this time\b)|'
  r'不要记|不要存|别记|别保存|do not (?:remember|save)',
);
final _change = RegExp(
  r'以后|今后|从现在|默认|固定|一直|偏好|改用|改成|换成|不再|取消|撤销|忘掉|忘记|不喜欢|之前.{0,32}作废|always|never|instead|no longer|forget|i prefer',
);
final _healthCorrection = RegExp(
  r'^(?:请|帮我)?(?:我(?:没有|没得过|从未|不是|并没|不再有|已痊愈|(?:之前|上次)说错)|忘掉|忘记|撤销|i (?:never had|do not have|no longer have)|forget)',
);
final _pendingChange = RegExp(
  r'^(?:以后|今后|从现在|默认|改用|改成|换成|不再|取消|撤销|忘掉|忘记|always |never |forget )[^\r\n]{0,96}',
  caseSensitive: false,
);
// A bare “推送” may refer to notifications rather than repository policy.
final _gitPushContext = RegExp(r'提交|代码|仓库|远端|远程|\b(?:git|commit|push|github|origin)\b');
final _pythonTopic = RegExp(r'\bpython\b');
final _question = RegExp(r'[？?]|吗$|呢$|能不能|要不要|是否|可不可以');
final _spacing = RegExp(r' +(?=[\u3400-\u9fff,:+()])|(?<=[\u3400-\u9fff,:+()]) +');

String? _plain(String text) {
  if (text.isEmpty || text.length > _maxMessageLength) return null;
  final normalized = text
      .trim()
      .toLowerCase()
      .replaceAll('，', ',')
      .replaceAll('：', ':')
      .replaceAll('（', '(')
      .replaceAll('）', ')')
      .replaceAll(RegExp(r'[。！!.]$'), '')
      .replaceAll(_spacing, '');
  if (normalized.isEmpty || _unsafe.hasMatch(normalized) || _privateSource.hasMatch(normalized)) return null;
  return normalized;
}

/// Accept only independent, durable assertions. An ambiguous replacement holds its own key, never other topics.
List<MemoryUpdate> extractMemoryChanges(String text) {
  // Long or multiline instructions may hide an exception. Only identify the affected key, never save a prefix.
  final holdOnly = text.length > _maxMessageLength || text.contains('\n') || text.contains('\r');
  final plain = _plain(holdOnly ? _pendingChange.matchAsPrefix(text)?.group(0) ?? '' : text);
  if (plain == null || _question.hasMatch(plain)) return const [];
  return _extract(plain, holdOnly: holdOnly);
}

List<MemoryUpdate> _extract(String plain, {bool holdOnly = false}) {
  final change = _change.hasMatch(plain);
  final correction = _healthCorrection.hasMatch(plain);
  final result = <MemoryUpdate>[];
  for (final MapEntry(key: key, value: rule) in _rules.entries) {
    if (key == 'pushPolicy' && !_gitPushContext.hasMatch(plain)) continue;
    final fact = holdOnly ? null : rule.assertions.entries.where((e) => e.value.hasMatch(plain)).singleOrNull?.key;
    if (fact == null && !((rule.topic.sensitive ? correction : change) && rule.subject.hasMatch(plain))) continue;
    result.add(MemoryUpdate(topic: rule.topic, key: key, kind: rule.kind, text: fact));
  }
  return result;
}

List<String> _intentKeys(String text) {
  final plain = _plain(text);
  if (plain == null || (!_question.hasMatch(plain) && _extract(plain).isNotEmpty)) return const [];
  final keys = <String>[];
  for (final MapEntry(key: key, value: rule) in _rules.entries) {
    if (rule.topic == MemoryTopic.python && !_pythonTopic.hasMatch(plain)) continue;
    if (rule.intent.hasMatch(plain)) keys.add(key);
  }
  if (keys.map((k) => _rules[k]!.topic).toSet().length != 1) return const [];
  return keys;
}

/// Determine the bucket before opening storage. A keyword alone is not a reason to retrieve a fact.
MemoryTopic? classifyMemoryQuery(String text) => _rules[_intentKeys(text).firstOrNull]?.topic;

/// Returns the complete, transient engine payload or an empty string. Not for insertion into user text.
String selectMemoryContext(
  MemoryTopic topic,
  Iterable<MemoryUpdate> records, {
  required String query,
  required String provider,
  required String model,
  required int maxBytes,
  required bool allowSensitive,
}) {
  final budget = maxBytes.clamp(0, _maxContextBytes);
  if (budget == 0 || topic.sensitive && !allowSensitive) return '';
  if (provider.length + model.length >= budget || provider.trim().isEmpty || model.trim().isEmpty) return '';
  final keys = _intentKeys(query);
  if (keys.isEmpty || _rules[keys.first]!.topic != topic) return '';
  final facts = <String, String?>{};
  for (final item in records) {
    if (item.topic != topic || !keys.contains(item.key) || !isValidMemoryUpdate(item)) continue;
    facts.update(item.key, (text) => text == item.text ? text : null, ifAbsent: () => item.text);
  }
  // Slot order gives restrictions priority over style. Never drop a restriction to make a shorter rule fit.
  var payload = '';
  final selected = <Map<String, String>>[];
  for (final key in keys) {
    final fact = facts[key];
    if (fact == null) continue;
    selected.add({'key': key, 'text': fact});
    final candidate = jsonEncode({'provider': provider, 'model': model, 'items': selected});
    if (utf8.encode(candidate).length > budget) break;
    payload = candidate;
    if (selected.length == _maxContextItems) break;
  }
  return payload;
}
