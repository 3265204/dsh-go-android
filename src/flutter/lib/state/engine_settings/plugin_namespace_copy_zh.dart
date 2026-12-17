import './schema_fields.dart';

// Chinese titles and enum labels for popular plugins, checked against the published version
// noted on each namespace. Copy only: no defaults, aliases or units.

// l10n:keep-begin Chinese-only data; namespace_copy excludes this table in English.
const pluginNamespaceTitlesZh = <String, String>{
  'dsh-context': '上下文管理',
  'imagegen': '图像生成工作台',
  'auto-review': 'AI 自动审查',
  'furongjun1999-dsh-memory': '灵枢记忆',
  'agent-teams': 'Agent 团队',
  'mobile-access': '移动端访问',
  'anime-find': '番剧搜索',
  'dsh-media': '图像与视频',
  'univer': '表格与文档',
};

const pluginNamespaceCopyZh = <String, Map<String, FieldCopy>>{
  // dsh-context 0.78.2; bundle row: dsh-context.
  'dsh-context': {
    'maxRequestSteps': FieldCopy(label: '最多保留的请求步数'),
    'maxKeptTurns': FieldCopy(label: '最多保留的对话轮数'),
    'maxEvents': FieldCopy(label: '最多保留的事件数'),
    'maxNodes': FieldCopy(label: '最多保留的节点数'),
    'maxArchiveNodes': FieldCopy(label: '最多保留的归档节点数'),
    'maxFileOps': FieldCopy(label: '最多保留的文件操作记录数'),
    'maxCommands': FieldCopy(label: '最多保留的命令数'),
    'maxCommandChars': FieldCopy(label: '命令字符数上限'),
    'defaultPlacement': FieldCopy(
      label: '上下文面板入口',
      choices: {'all': '全部', 'tab': '标签页', 'sidebar': '侧边栏', 'hide': '隐藏'},
    ),
    'defaultGranularity': FieldCopy(label: '趋势图统计单位', choices: {'step': '步骤', 'turn': '轮次'}),
    'defaultTrendMode': FieldCopy(label: '趋势图显示方式', choices: {'total': '总量', 'delta': '增量'}),
    'defaultDeltaBase': FieldCopy(label: '上下文对比基准', choices: {'step': '步骤', 'turn': '轮次'}),
    'defaultToolSort': FieldCopy(label: '工具定义排序方式', choices: {'size': '按大小', 'count': '按次数', 'name': '按名称'}),
    'defaultFileSort': FieldCopy(
      label: '文件活动排序方式',
      choices: {'count': '按次数', 'lines': '按行数', 'latest': '按最近活动时间', 'path': '按路径', 'name': '按文件名'},
    ),
    'insightsEntry': FieldCopy(label: '上下文洞察', choices: {'show': '显示', 'hide': '隐藏'}),
    'defaultDurationCurve': FieldCopy(label: '趋势图中的耗时曲线', choices: {'show': '显示', 'hide': '隐藏'}),
    'overviewAutoSteps': FieldCopy(
      label: '自动显示趋势总览的步数',
      choices: {'100': '100 步', '200': '200 步', '300': '300 步', 'off': '关闭'},
    ),
    'defaultOverviewRange': FieldCopy(
      label: '上下文洞察的默认时间范围',
      choices: {'today': '今天', '7d': '近 7 天', '30d': '近 30 天', 'all': '全部'},
    ),
    'fleetTab': FieldCopy(label: '编队标签页', choices: {'show': '显示', 'hide': '隐藏'}),
    'promptPrefix': FieldCopy(label: '系统提示词前缀', hint: '这段文字会加在系统提示词开头。'),
    'promptSuffix': FieldCopy(label: '系统提示词后缀', hint: '这段文字会加在系统提示词末尾。'),
  },
  // @dickpy/dsh-imagegen 1.10.0; bundle row: imagegen.
  'imagegen': {
    'enabled': FieldCopy(label: '启用插件', hint: '关闭后将无法使用图片生成面板。'),
    'announceToAgent': FieldCopy(label: '让 Agent 了解图片生成功能', hint: '在系统提示词中介绍插件的功能。'),
    'allowAgentImageGeneration': FieldCopy(label: '允许 Agent 生成图片', hint: '关闭后，你仍可在侧边栏的工作台生成图片。'),
    'channels': FieldCopy(label: '图片生成渠道', hint: '设置服务商和可用模型。'),
    'defaultChannelId': FieldCopy(label: '默认渠道 ID'),
    'defaultModel': FieldCopy(label: '默认模型'),
    'promptApiUrl': FieldCopy(label: '对话 API 地址'),
    'promptApiKey': FieldCopy(label: '对话 API 密钥（可选）'),
    'promptModel': FieldCopy(label: '对话模型'),
    'localStoragePath': FieldCopy(label: '本地图片保存位置'),
    'storageEnabled': FieldCopy(label: '将图片同步到对象存储', hint: '在后台把本地图片上传到指定的存储桶。'),
    'storageEndpoint': FieldCopy(label: '接口地址（包含存储桶名称）'),
  },
  // dsh-auto-review 0.15.0; bundle row: auto-review.
  'auto-review': {
    'enableByDefault': FieldCopy(label: '默认启用自动审查'),
    'toolsPolicy.default': FieldCopy(
      label: '默认审查方式',
      hint: '未单独设置的工具按此方式处理。',
      choices: {'ai': 'AI 审查', 'human': '人工审查', 'never': '拒绝请求'},
    ),
    'reviewerModel': FieldCopy(label: '审查模型'),
    'reviewerModelProvider': FieldCopy(label: '审查模型服务商'),
    'reviewerTimeoutMs': FieldCopy(label: '审查超时时间'),
    'reviewerGuidance': FieldCopy(label: '审查说明'),
    'maxReviewsPerTurn': FieldCopy(label: '每轮审查次数上限'),
    'maxFailuresPerTurn': FieldCopy(label: '每轮失败次数上限'),
    'contextBudget.turns': FieldCopy(label: '审查时参考的对话轮数'),
    'contextBudget.maxChars': FieldCopy(label: '审查上下文字符数上限'),
    'language': FieldCopy(label: '审查语言', choices: {'en': '英语', 'zh': '中文'}),
  },
  // @furongjun1999/dsh-memory 0.9.17; bundle row: furongjun1999-dsh-memory.
  'furongjun1999-dsh-memory': {
    'serverName': FieldCopy(label: '记忆服务名称'),
    'python': FieldCopy(label: 'Python 程序路径'),
    'dbPath': FieldCopy(label: '记忆数据库路径'),
    'identity': FieldCopy(label: '身份名称'),
    'toolAliases': FieldCopy(label: '兼容旧工具名', hint: '仍可用旧名称调用工具。'),
    'memory.userMessage': FieldCopy(label: '记住我的消息'),
    'memory.assistantMessage': FieldCopy(label: '记住助手的回复'),
    'memory.toolResult': FieldCopy(label: '记住工具返回的结果'),
    'memory.autoRecall': FieldCopy(label: '自动查找相关记忆'),
    'memory.autoRecallLimit': FieldCopy(label: '自动查找的记忆条数上限'),
    'memory.contextWindow.enabled': FieldCopy(label: '保留近期对话记录', hint: '记录近期对话，并将记录加入上下文。'),
    'memory.contextWindow.turns': FieldCopy(label: '最多保留的记录条数', hint: '按记录条数计算，一轮对话可能包含多条记录。'),
    'toolCallTimeoutMs': FieldCopy(label: '工具调用超时时间'),
  },
  // @nanmicoder/dsh-agent-teams 0.1.27; bundle row: agent-teams.
  'agent-teams': {
    'stateDir': FieldCopy(label: '团队数据保存位置', hint: '在此保存团队和消息的状态。'),
    'memberProvider': FieldCopy(label: '成员启动方式'),
    'memberModel': FieldCopy(label: '成员模型'),
    'memberLlmProvider': FieldCopy(label: '成员模型服务商'),
    'executionPrompt': FieldCopy(label: '成员执行任务时的提示词'),
    'maxMembers': FieldCopy(label: '成员数量上限'),
    'memberMaxDepth': FieldCopy(label: '成员可创建的子代理层数上限', hint: '设为 0 时，成员不能再创建子代理。'),
    'profiles': FieldCopy(label: '团队配置方案'),
    'slashCommand': FieldCopy(label: '斜杠命令入口'),
  },
  // dsh-mobile 0.7.0; bundle row: mobile-access.
  'mobile-access': {
    'listenHost': FieldCopy(label: '监听地址'),
    'listenPort': FieldCopy(label: '监听端口'),
    'publicOrigin': FieldCopy(label: '公开访问地址'),
    'upstreamOrigin': FieldCopy(label: '上游服务地址'),
    'setupFile': FieldCopy(label: '访问设置文件'),
    'stateFile': FieldCopy(label: '设备状态文件'),
    'customCssFile': FieldCopy(label: '自定义样式文件'),
    'customScriptFile': FieldCopy(label: '自定义脚本文件'),
    'maxDevices': FieldCopy(label: '设备数量上限'),
    'maxSessions': FieldCopy(label: '会话数量上限'),
    'maxConnections': FieldCopy(label: '连接数量上限'),
    'upstreamTimeoutMs': FieldCopy(label: '上游请求超时时间'),
  },
  // @cocofhu/anime-find 0.1.12; bundle row: anime-find.
  'anime-find': {
    'mikanHost': FieldCopy(label: 'Mikan 站点'),
    'anibtHost': FieldCopy(label: 'AniBT 站点'),
    'gardenHost': FieldCopy(label: 'AnimeGarden API'),
    'timeoutMs': FieldCopy(label: '上游请求超时时间'),
    'userAgent': FieldCopy(label: '请求标识（User-Agent）'),
    'maxResults': FieldCopy(label: '搜索结果上限'),
    'sources': FieldCopy(label: '启用的搜索源'),
    'streamEnabled': FieldCopy(label: '在线播放'),
    'streamRules': FieldCopy(label: '播放地址提取规则', hint: '使用 CSS 选择器、XPath 或脚本提取播放地址。'),
  },
  // @ccch1mneyyy/dsh-media 0.2.1; bundle row: dsh-media.
  'dsh-media': {
    'services': FieldCopy(label: '媒体服务'),
    'defaults.serviceId': FieldCopy(label: '默认服务 ID', hint: '留空时使用第一个已配置的服务。'),
    'defaults.modelId': FieldCopy(label: '默认模型 ID', hint: '留空时使用该服务的第一个模型。'),
    'limits.maxVideoBytes': FieldCopy(label: '原始视频大小上限'),
    'limits.maxImages': FieldCopy(label: '每次可提交的图片数量上限'),
    'limits.maxImageBytes': FieldCopy(label: '单张原图大小上限'),
    'limits.maxResponseBytes': FieldCopy(label: '服务响应大小上限'),
    'limits.maxTotalImageBytes': FieldCopy(label: '每次提交的原图总大小上限'),
  },
  // dsh-univer-office 0.3.9; bundle row: univer.
  'univer': {
    'autoOpenLivePreview': FieldCopy(label: '自动打开实时预览'),
    'conversationReviewCards': FieldCopy(label: '会话审阅卡片'),
    'gatewayPort': FieldCopy(label: '协作网关端口'),
    'autoStartGateway': FieldCopy(label: '自动启动协作网关'),
    'gatewayStartupTimeoutMs': FieldCopy(label: '网关启动超时时间'),
    'gatewayRequestTimeoutMs': FieldCopy(label: '网关请求超时时间'),
    'screenshotMaxPages': FieldCopy(label: '截图页数上限'),
    'screenshotMaxPixels': FieldCopy(label: '截图像素数上限'),
    'browserExecutablePath': FieldCopy(label: '浏览器程序路径'),
    'resourceCacheRoot': FieldCopy(label: '资源缓存目录'),
  },
};
// l10n:keep-end
