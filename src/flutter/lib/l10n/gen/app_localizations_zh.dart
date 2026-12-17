// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class L10nZh extends L10n {
  L10nZh([String locale = 'zh']) : super(locale);

  @override
  String get a11yRestoreTitle => '自动恢复无障碍';

  @override
  String get searchKwA11yRestore => '无障碍,恢复,重连,自动恢复,掉线,授权,ADB,Shizuku,Sui,root';

  @override
  String get a11yRestoreNeedsGrant => '需要授权';

  @override
  String get a11yRestoreNotice => '开启后，即使你在系统设置里关闭无障碍，DSH Go 也会尝试重新开启。要停止手机操控，请先在 DSH Go 里关闭此功能。';

  @override
  String get a11yRestoreForceStop => '如果 DSH Go 被系统强行停止，请重新打开 App，再检查无障碍状态。';

  @override
  String get a11yRestoreGrant => '授权并开启';

  @override
  String get a11yRestoreGrantShizuku => '通过 Shizuku 授予';

  @override
  String get a11yRestoreGrantShizukuPermission => '先授权 Shizuku，再授予权限';

  @override
  String get a11yRestoreGrantAdb => '通过自连 ADB 授予';

  @override
  String get a11yRestoreRootNote => '通过已授权的 root 连接，只授予这一项权限。';

  @override
  String get a11yRestoreSetup => '配置 Shizuku 或无线调试';

  @override
  String get a11yRestoreWaiting => '请在 Shizuku 的授权弹窗中做出选择。';

  @override
  String get a11yRestoreWaitingSui => '请在 Sui 的授权弹窗中做出选择。';

  @override
  String get a11yRestoreComputer => '也可以连接电脑，执行一次：';

  @override
  String get a11yRestoreCopy => '复制授权命令';

  @override
  String get a11yRestoreCopied => '授权命令已复制';

  @override
  String get accessPickTitle => '设置系统权限';

  @override
  String get accessPickMessage => '选择你要用的功能，再决定是否授权。跳过也能聊天，之后可在设置里调整。';

  @override
  String get accessPickConfirm => '逐项授权';

  @override
  String get accessReviewIntro => '逐项查看权限用途。可单独授权或跳过，不影响普通聊天。';

  @override
  String get accessReviewStart => '逐项查看';

  @override
  String get accessNextItem => '下一项';

  @override
  String get accessSkipItem => '跳过此项';

  @override
  String get accessUseExisting => '使用这项权限';

  @override
  String get accessAlreadyOnReview => '系统已授权，无需再次申请。';

  @override
  String get accessOnNotUsed => '系统已授权，未允许 AI 使用';

  @override
  String get accessSkip => '跳过';

  @override
  String get accessFeatureFiles => '读写手机里的文件';

  @override
  String get accessFeatureFilesNeeds => '允许后，AI 才能按你的要求读写共享文件。';

  @override
  String get accessFeaturePhone => '手机操控';

  @override
  String get accessFeaturePhoneNeeds => '无障碍用于读取界面和代你点按，通知用来提醒你确认。';

  @override
  String get accessFeatureBackground => '后台持续运行';

  @override
  String get accessFeatureBackgroundNeeds => '允许通知并调整省电设置，切到别的 App 后更不容易中断任务。';

  @override
  String get accessFeatureAlerts => '回复提醒';

  @override
  String get accessFeatureAlertsNeeds => '需要通知权限';

  @override
  String get accessFilesRiskBody => 'AI 可读取和修改共享存储中的文件，包括照片、下载的文件和文档。';

  @override
  String accessStepCount(int index, int total) {
    return '$index / $total';
  }

  @override
  String get accessOpenSettings => '去设置';

  @override
  String get accessItsSet => '设好了';

  @override
  String get accessOpenAgain => '再去一次';

  @override
  String get accessIsOn => '已开启';

  @override
  String get accessNotOnYet => '未授权。可重试或跳过。';

  @override
  String get accessDidYouSet => '在那一页打开了吗？';

  @override
  String accessWhere(String path) {
    return '位置：$path';
  }

  @override
  String get accessOpenFailed => '打不开系统设置。你可以重试，或从手机设置里手动开启。';

  @override
  String get accessCalendarTitle => '允许读取日历';

  @override
  String get accessCalendarWhy => 'AI 按你的要求查日程时，可以读取手机日历里的标题和时间，不会新增或修改日程。';

  @override
  String get accessStorageTitle => '允许访问文件';

  @override
  String get accessStorageWhy => '允许后，AI 可以按你的要求读取或修改手机共享存储里的文件，例如照片、下载和文档。';

  @override
  String get accessNotifyTitle => '允许通知';

  @override
  String get accessNotifyWhy => '任务完成或需要你确认时，可以发系统通知。';

  @override
  String get accessBatteryTitle => '允许在后台运行';

  @override
  String get accessBatteryWhy => '切到别的 App 后，系统更不容易因为省电而中止任务，可能会增加耗电。';

  @override
  String get accessVendorBackgroundWhy => '减少系统在切走或锁屏后断网、停止任务的情况。';

  @override
  String get accessAutostartTitle => '允许自启动';

  @override
  String get accessAutostartWhy => '允许手机在系统条件满足时重新启动 App，有助于恢复后台任务。';

  @override
  String accessVivoAutostartPath(String app) {
    return '权限管理 › 自启动 › $app';
  }

  @override
  String accessXiaomiAutostartPath(String app) {
    return '应用管理 › $app › 自启动';
  }

  @override
  String get accessA11yTitle => '无障碍服务';

  @override
  String get accessA11yWhy => '执行手机任务时读取屏幕并点按或滑动。可单独设置需要确认的操作。';

  @override
  String get accessDndWhy => 'AI 可通过 Shizuku 在独立画面中操作，减少对主屏的占用。使用时请保持亮屏并解锁。';

  @override
  String get accessDndSetUp => '设置不打扰模式';

  @override
  String get accessPopupTitle => '允许后台弹出界面';

  @override
  String get accessPopupWhy => '完成手机任务后，可以从后台回到 DSH Go 界面。';

  @override
  String accessVivoPopupPath(String app) {
    return '权限管理 › $app › 后台弹出界面';
  }

  @override
  String accessXiaomiPopupPath(String app) {
    return '应用管理 › $app › 其他权限 › 后台弹出界面';
  }

  @override
  String get accessStateOn => '已开启';

  @override
  String get accessStateOff => '未开启';

  @override
  String get accessStateVisited => '已手动确认';

  @override
  String get accessStateUnknown => '需手动确认';

  @override
  String get accessSummaryAllSet => '权限设置完成';

  @override
  String accessSummaryLeft(int count) {
    return '$count 项权限待设置';
  }

  @override
  String get accessSummaryMessage => '未授权不影响文字聊天。可稍后在「设置 › 系统权限」中调整。';

  @override
  String get accessFinishFailed => '设置没有保存完成。请重试。';

  @override
  String get accessPageTitle => '系统权限';

  @override
  String get accessPageSubtitle => '查看各项权限的用途和当前状态。';

  @override
  String get accessReadFailed => '无法读取权限状态。可重新检查或跳过。';

  @override
  String get accessGrantAction => '申请权限';

  @override
  String get accessWait => '正在检查权限…';

  @override
  String get accessPoll => '重新检查';

  @override
  String get activityThinkingUntangle => '正在思考…';

  @override
  String get activityThinkingWorkThrough => '正在思考…';

  @override
  String get activityThinkingGears => '正在思考…';

  @override
  String get activityThinkingSecond => '正在思考…';

  @override
  String get activityThinkingSmoking => '正在思考…';

  @override
  String get activityThinkingOnIt => '正在思考…';

  @override
  String get activityThinkingNoRush => '正在思考…';

  @override
  String get activityThinkingPonder => '正在思考…';

  @override
  String get activityThinkingLogic => '正在思考…';

  @override
  String get activityThinkingBrain => '正在思考…';

  @override
  String get activityThinkingSort => '正在思考…';

  @override
  String get activityThinkingMemory => '正在思考…';

  @override
  String get activityThinkingStorm => '正在思考…';

  @override
  String get activityThinkingSavor => '正在思考…';

  @override
  String get activityThinkingMoment => '正在思考…';

  @override
  String get activityThinkingHeadScratch => '正在思考…';

  @override
  String get activityThinkingPlayOut => '正在思考…';

  @override
  String get activityThinkingLoading => '正在思考…';

  @override
  String get activityThinkingMulling => '正在思考…';

  @override
  String get activityThinkingBreakDown => '正在思考…';

  @override
  String get activityThinkingTrain => '正在思考…';

  @override
  String get activityThinkingSomething => '正在思考…';

  @override
  String get activityThinkingJog => '正在思考…';

  @override
  String get activityThinkingPicture => '正在思考…';

  @override
  String get activityThinkingBubbles => '正在思考…';

  @override
  String get activityThinkingWaves => '正在思考…';

  @override
  String get activityThinkingCoffee => '正在思考…';

  @override
  String get activityThinkingDraft => '正在思考…';

  @override
  String get activityThinkingComing => '正在思考…';

  @override
  String get activityThinkingBubbling => '正在思考…';

  @override
  String get activityThinkingTackle => '正在思考…';

  @override
  String get activityThinkingSpark => '正在思考…';

  @override
  String get activityThinkingLogicFirst => '正在思考…';

  @override
  String get activityThinkingLocate => '正在思考…';

  @override
  String get activityThinkingInvestigate => '正在思考…';

  @override
  String get activityThinkingGif => '正在思考…';

  @override
  String get activityThinkingLook => '正在思考…';

  @override
  String get activityThinkingInteresting => '正在思考…';

  @override
  String get activityThinkingHands => '正在思考…';

  @override
  String get activityThinkingFiveMinutes => '正在思考…';

  @override
  String get activityThinkingSerious => '正在思考…';

  @override
  String get activityThinkingTricky => '正在思考…';

  @override
  String get activityThinkingAscend => '正在思考…';

  @override
  String get activityThinkingAlmostPromise => '正在思考…';

  @override
  String get activityThinkingLongWay => '正在思考…';

  @override
  String get activityThinkingWrapping => '正在思考…';

  @override
  String get activityThinkingSong => '正在思考…';

  @override
  String get activityThinkingBigMove => '正在思考…';

  @override
  String get activityThinkingSimple => '正在思考…';

  @override
  String get activityThinkingOneMinute => '正在思考…';

  @override
  String get activityThinkingChallenge => '正在思考…';

  @override
  String get activityThinkingDig => '正在思考…';

  @override
  String get activityThinkingNotSimple => '正在思考…';

  @override
  String get activityThinkingDeep => '正在思考…';

  @override
  String get activityThinkingBurning => '正在思考…';

  @override
  String get activityThinkingNearlyClear => '正在思考…';

  @override
  String get activityThinkingTwisty => '正在思考…';

  @override
  String get activityThinkingWorkout => '正在思考…';

  @override
  String get activityThinkingStay => '正在思考…';

  @override
  String get activityThinkingCloser => '正在思考…';

  @override
  String get activityThinkingThirtySeconds => '正在思考…';

  @override
  String get activityThinkingSoon => '正在思考…';

  @override
  String get activityThinkingAnotherPass => '正在思考…';

  @override
  String get activityThinkingTrack => '正在思考…';

  @override
  String get activityThinkingLead => '正在思考…';

  @override
  String get activityThinkingCircles => '正在思考…';

  @override
  String get activityThinkingAnyMoment => '正在思考…';

  @override
  String get activityThinkingStillLocate => '正在思考…';

  @override
  String get activityWaitingCall => '正在等待模型回复…';

  @override
  String get activityWaitingOnWay => '正在等待模型回复…';

  @override
  String get activityWaitingSpeak => '正在等待模型回复…';

  @override
  String get activityWaitingWords => '正在等待模型回复…';

  @override
  String get activityWaitingAwake => '正在等待模型回复…';

  @override
  String get activityWaitingStretch => '正在等待模型回复…';

  @override
  String get activityWaitingYawn => '正在等待模型回复…';

  @override
  String get activityWaitingComing => '正在等待模型回复…';

  @override
  String get activityWaitingText => '正在等待模型回复…';

  @override
  String get activityWaitingQueue => '正在等待模型回复…';

  @override
  String get activityWaitingBrew => '正在等待模型回复…';

  @override
  String get activityWaitingWater => '正在等待模型回复…';

  @override
  String get activityWaitingWarmup => '正在等待模型回复…';

  @override
  String get activityWaitingMeditate => '正在等待模型回复…';

  @override
  String get activityWaitingBlink => '正在等待模型回复…';

  @override
  String get activityWaitingMoment => '正在等待模型回复…';

  @override
  String get activityWritingWords => '正在生成回复…';

  @override
  String get activityWritingTyping => '正在生成回复…';

  @override
  String get activityWritingInspired => '正在生成回复…';

  @override
  String get activityWritingOnIt => '正在生成回复…';

  @override
  String get activityWritingCareful => '正在生成回复…';

  @override
  String get activityWritingFlow => '正在生成回复…';

  @override
  String get activityWritingPlain => '正在生成回复…';

  @override
  String get activityWritingIdeas => '正在生成回复…';

  @override
  String get activityWritingKeys => '正在生成回复…';

  @override
  String get activityWritingAlmost => '正在生成回复…';

  @override
  String get activityWritingTell => '正在生成回复…';

  @override
  String get activityWritingFast => '正在生成回复…';

  @override
  String get activityWritingBreeze => '正在生成回复…';

  @override
  String get activityWritingFormat => '正在生成回复…';

  @override
  String get activityNightAscend => '修仙中…';

  @override
  String get activityNightHello => '深夜冒泡';

  @override
  String get activityNightOwl => '你也是夜猫子呀';

  @override
  String get activityNightMoon => '月亮不睡我不睡';

  @override
  String get activityNightSlow => '夜里脑子慢，谅解';

  @override
  String get activityNightChampion => '熬夜冠军上线';

  @override
  String get activityNightSleepy => '困了，但能行';

  @override
  String get activityNightMidnight => '过了零点照样肝';

  @override
  String get activityNightOpen => '深夜档营业';

  @override
  String get activityNightStars => '星星都睡了';

  @override
  String get activityNightDawn => '凌晨还在死磕';

  @override
  String get activityWeekendChill => '周末摸鱼中';

  @override
  String get activityWeekendHere => '周末也在！';

  @override
  String get activityWeekendCompany => '放假也陪你';

  @override
  String get activityWeekendOnline => '周末不关机';

  @override
  String get activityWeekendSneak => '周末偷着卷';

  @override
  String get activityWeekendWorking => '周末也在卷？';

  @override
  String get activityWeekendMode => '周末模式 ON';

  @override
  String get activityWeekendBugs => '周末在修 bug';

  @override
  String get activityWeekendSkin => '周末限定皮肤';

  @override
  String get activityNewYearCheers => '新年快乐！';

  @override
  String get activityNewYearDay => '元旦快乐';

  @override
  String get activityNewYearBugs => '新的一年，新的 bug';

  @override
  String get activityNewYearFirstLine => '新年第一行代码';

  @override
  String get activityNewYearWork => '开工大吉';

  @override
  String get activityValentineCode => '情人节也在敲代码';

  @override
  String get activityValentineLove => '代码才是真爱';

  @override
  String get activityValentineDate => '今天不约会？';

  @override
  String get activityValentineKeyboard => '键盘就是玫瑰';

  @override
  String get activityPiDay => 'π 节快乐';

  @override
  String get activityPiCircle => '今天的圆格外圆';

  @override
  String get activityAprilFools => '愚人节快乐';

  @override
  String get activityAprilBug => '这个 bug 是假的吧';

  @override
  String get activityAprilErrors => '小心假报错';

  @override
  String get activityAprilKidding => '骗你的，没报错';

  @override
  String get activityLaborWorking => '劳动节还在卷';

  @override
  String get activityLaborPride => '劳动最光荣';

  @override
  String get activityLaborSpirit => '打工人打工魂';

  @override
  String get activityChildrenDay => '儿童节快乐';

  @override
  String get activityChildrenHeart => '谁还不是个宝宝';

  @override
  String get activityChildrenCode => '今天代码要写得可爱';

  @override
  String get activityProgrammerCheers => '1024 程序员节快乐';

  @override
  String get activityProgrammerDay => '今天是程序员节';

  @override
  String get activityProgrammer1024 => '1024，节日快乐';

  @override
  String get activityProgrammerCode => '程序员节也在写代码';

  @override
  String get activityHalloween => '万圣节快乐';

  @override
  String get activityHalloweenTreat => '不给糖就捣蛋';

  @override
  String get activityHalloweenCode => '代码也会吓人';

  @override
  String get activityChristmasEve => '平安夜快乐';

  @override
  String get activityChristmasEveThinking => '平安夜还在肝';

  @override
  String get activityChristmasEveGift => '今晚写代码有礼物';

  @override
  String get activityChristmas => '圣诞快乐';

  @override
  String get activityChristmasCompany => '圣诞也陪你';

  @override
  String get activityChristmasEgg => '圣诞限定彩蛋';

  @override
  String get activityChristmasReindeer => '麋鹿送代码来了';

  @override
  String get activityYearEndEve => '跨年夜';

  @override
  String get activityYearEndLast => '今年最后一把';

  @override
  String get activityYearEndReady => '准备跨年';

  @override
  String get activityYearEndSeeYou => '明年见！';

  @override
  String get activityZodiacRat => '鼠';

  @override
  String get activityZodiacOx => '牛';

  @override
  String get activityZodiacTiger => '虎';

  @override
  String get activityZodiacRabbit => '兔';

  @override
  String get activityZodiacDragon => '龙';

  @override
  String get activityZodiacSnake => '蛇';

  @override
  String get activityZodiacHorse => '马';

  @override
  String get activityZodiacGoat => '羊';

  @override
  String get activityZodiacMonkey => '猴';

  @override
  String get activityZodiacRooster => '鸡';

  @override
  String get activityZodiacDog => '狗';

  @override
  String get activityZodiacPig => '猪';

  @override
  String get activityLunarCheers => '春节快乐！';

  @override
  String get activityLunarCode => '过年还在写代码';

  @override
  String get activityLunarEnvelope => '红包拿来';

  @override
  String get activityLunarSpring => '新春快乐';

  @override
  String get activityLunarGreeting => '过年好';

  @override
  String get activityLunarCodeGreeting => '代码也拜个年';

  @override
  String get activityRareSsr => 'SSR！稀有彩蛋';

  @override
  String get activityRareUr => 'UR 掉落';

  @override
  String get activityRareLegend => '金色传说！';

  @override
  String get activityRareOrange => '出金了！';

  @override
  String get activityRareEgg => '彩蛋砸脸';

  @override
  String get activityRareChosen => '天选时刻';

  @override
  String get activityRareHidden => '你发现了隐藏款';

  @override
  String get activityRareChat => '触发隐藏对话';

  @override
  String get activityRareMax => '稀有度 MAX';

  @override
  String get activityRareLucky => '欧皇降临';

  @override
  String get activityRareCritical => '暴击了';

  @override
  String get activityRareNextLevel => '这波在大气层';

  @override
  String get activityFailCrash => '这一步未完成';

  @override
  String get activityFailOops => '这一步未完成';

  @override
  String get activityFailRun => '这一步未完成';

  @override
  String get activityFailTrip => '这一步未完成';

  @override
  String get activityFailWrong => '这一步未完成';

  @override
  String get activityFailHiccup => '这一步未完成';

  @override
  String get activityFailBroken => '这一步未完成';

  @override
  String get activityFailLocal => '这一步未完成';

  @override
  String get activityFailYesterday => '这一步未完成';

  @override
  String get activityFailTough => '这一步未完成';

  @override
  String get activityFailCrack => '这一步未完成';

  @override
  String get activityFailPressure => '这一步未完成';

  @override
  String get activityFailCareless => '这一步未完成';

  @override
  String get activityFailSlip => '这一步未完成';

  @override
  String get activityFailTryAgain => '这一步未完成';

  @override
  String get activityFailChance => '这一步未完成';

  @override
  String get activityTestGreen => '测试全绿';

  @override
  String get activityTestAllGreen => '全绿，舒服';

  @override
  String get activityTestFirstTry => '一次过！';

  @override
  String get activityTestNoErrors => '没报错';

  @override
  String get activityTestPassed => '过了过了';

  @override
  String get activityTestSolid => '稳了';

  @override
  String get activityTestRed => '红了，看看哪挂了';

  @override
  String get activityTestInvestigate => '测试挂了，排查一下';

  @override
  String get activityTestStubborn => '有个用例不服';

  @override
  String get activityTestFix => '红灯，再改改';

  @override
  String get activityGitCommitSave => '提交了，存个档';

  @override
  String get activityGitSaved => '存档成功';

  @override
  String get activityGitCommitRelief => 'commit 一下，安心';

  @override
  String get activityGitPushed => '推上去了';

  @override
  String get activityGitPushDone => 'push 完成，起飞';

  @override
  String get activityGitCodeOut => '代码出门了';

  @override
  String get activityInstallDone => '依赖装好了';

  @override
  String get activityInstallInternet => '下载了半个互联网';

  @override
  String get activityInstallPackages => '包都到齐了';

  @override
  String get activityMilestoneFive => '工具 x5，手感来了';

  @override
  String get activityMilestoneTen => '工具连击 x10';

  @override
  String get activityMilestoneTwenty => '工具 x20，停不下来';

  @override
  String get activityMilestoneFifty => '工具 x50，劳模本模';

  @override
  String get activityRetryWait => '稍等，重试中';

  @override
  String get activityRetryBackoff => '刚被拒了，退避一下';

  @override
  String get activityRetryKnock => '再敲一次门';

  @override
  String get activityRateLimited => '被限流了，缓缓再试';

  @override
  String get activityRate429 => '429 了，歇口气再来';

  @override
  String get activityRateQueue => '排队的人有点多';

  @override
  String get activityCompactContext => '收拾一下上下文…';

  @override
  String get activityCompactBag => '整理背包中…';

  @override
  String get activityCompactSpace => '腾地方中';

  @override
  String get activityCompactMemory => '给记忆瘦个身';

  @override
  String get activityCompactChats => '打包旧对话';

  @override
  String get activityReminderWater => '半小时了，喝口水？';

  @override
  String get activityReminderTenMinutes => '10 分钟了，这活不小';

  @override
  String get activityDiffTitle => '本轮改动';

  @override
  String get activityDiffCopied => '已复制补丁';

  @override
  String get activityDiffNoWrap => '不换行';

  @override
  String get activityDiffWrap => '自动换行';

  @override
  String get activityDiffCopy => '复制补丁';

  @override
  String get activityDiffEmpty => '空文件，没有可显示的改动';

  @override
  String get activityDiffNewFile => '新建文件';

  @override
  String get activityDiffUnknownLines => '行号未知';

  @override
  String get activityDiffCopyPath => '复制路径';

  @override
  String get activityThinking => '思考';

  @override
  String get activityReplyInterrupted => '回复（已中断）';

  @override
  String get activityWaitingApproval => '等待你确认';

  @override
  String get activityWaitingAnswer => '等待你回答';

  @override
  String get activityWriting => '写回复中';

  @override
  String get activityThinkingNow => '正在思考…';

  @override
  String get activityRetrying => '重试中';

  @override
  String get activityCompacting => '压缩上下文';

  @override
  String get activityVerbRun => '跑';

  @override
  String get activityVerbWrite => '写';

  @override
  String get activityVerbEdit => '改';

  @override
  String get activityVerbImage => '看图';

  @override
  String get activityVerbRead => '读';

  @override
  String get activityVerbFind => '找';

  @override
  String get activityVerbSearch => '搜';

  @override
  String get activityVerbWebSearch => '搜网页';

  @override
  String get activityVerbWebView => '看网页';

  @override
  String get activityVerbSubagent => '派子代理';

  @override
  String get activityVerbTodo => '更新待办';

  @override
  String get activitySecretHide => '隐藏密钥';

  @override
  String get activitySecretShow => '显示密钥';

  @override
  String get activitySlashNoMatch => '没有匹配的指令，按普通消息发送';

  @override
  String get activitySlashCommands => '指令';

  @override
  String get activitySlashEnterArgs => '输入参数后发送';

  @override
  String get activitySlashRunIntent => '命令，执行';

  @override
  String get activitySlashInsertIntent => '命令，填入';

  @override
  String get activitySlashSkillIntent => '技能，填入';

  @override
  String get activityStepTitle => '步骤详情';

  @override
  String get activityStepMissing => '这一步不在已加载的记录里';

  @override
  String get activityStepQuestion => '提问';

  @override
  String get activityStepSuccess => '成功';

  @override
  String get activityStepIncomplete => '结果不全';

  @override
  String get activityStepNeedsPermission => '需要授权';

  @override
  String get activityTools => '工具';

  @override
  String get activityStepDispatched => '发出';

  @override
  String get activityStepExecution => '执行';

  @override
  String get activityStepLocation => '所在';

  @override
  String get activityStepArguments => '参数';

  @override
  String get activityStepChanges => '改动';

  @override
  String get activityStepFullScreen => '全屏查看';

  @override
  String get activityStepReadContent => '读到的内容';

  @override
  String get activityStepWrittenContent => '写入的内容';

  @override
  String get activityStepError => '错误';

  @override
  String get activityOutput => '输出';

  @override
  String get activityStepResult => '结果';

  @override
  String get activityStepDeclined => '你拒绝了这次调用';

  @override
  String get activityStepNoOutput => '没有输出';

  @override
  String get activityStepStart => '开始';

  @override
  String get activityDuration => '用时';

  @override
  String get activityFirstToken => '首字';

  @override
  String get activityStepGeneration => '生成';

  @override
  String get activityStepSpeed => '速度';

  @override
  String get activityModel => '模型';

  @override
  String get activityStepTiming => '计时';

  @override
  String get activityUsage => '用量';

  @override
  String get activityInput => '输入';

  @override
  String get activityStepCacheHit => '  命中缓存';

  @override
  String get activityStepCacheMiss => '  未命中';

  @override
  String get activityStepCacheWrite => '  写入缓存';

  @override
  String get activityStepReasoning => '  推理';

  @override
  String get activityStepAnswer => '  回答';

  @override
  String get activityStepThinking => '思考过程';

  @override
  String get activityStepExplanation => '说明';

  @override
  String get activityStepToolCalls => '本步调用的工具';

  @override
  String get activityStepProcessing => '模型正在处理';

  @override
  String get activityApprovalAllowed => '允许了';

  @override
  String get activityApprovalUnanswered => '无人确认';

  @override
  String get activityApprovalAnswered => '已答复';

  @override
  String get activityToolRead => '读取';

  @override
  String get activityToolWrite => '写入';

  @override
  String get activityToolCall => '调用工具';

  @override
  String get activityTraceTitle => '本轮轨迹';

  @override
  String get activityTraceNotLoaded => '本轮记录尚未加载';

  @override
  String get activityTraceOutputLimit => '输出达到上限';

  @override
  String get activityTraceEngineRestarted => '引擎重启，已中断';

  @override
  String get activityTraceBlocked => '已被拦截';

  @override
  String get activityTraceHeading => '本轮轨迹  ';

  @override
  String get activityTraceWaiting => '等你';

  @override
  String get activityTraceNoSteps => '本轮没有可计时的步骤';

  @override
  String get activityUsageInputIncludesCache => '输入含缓存命中';

  @override
  String get activityCacheHit => '缓存命中';

  @override
  String get activitySummaryTodo => '更新了待办';

  @override
  String get activityUsageBalance => 'DeepSeek 余额';

  @override
  String get activityUsageContext => '上下文';

  @override
  String get activityUsageChat => '本对话';

  @override
  String get activityUsageAfterMessage => '发送消息后显示';

  @override
  String get activityUsageWaiting => '等待上下文用量数据';

  @override
  String get activityUsageProjected => '预计下次请求';

  @override
  String get activityUsageLastRequest => '上次请求';

  @override
  String get activityUsageBreakdownEstimate => '分项单独估算，合计可能略有出入';

  @override
  String get activityUsageCumulativeInput => '累计输入';

  @override
  String get activityUsageContextFull => '上下文将满，发送 /compact 可压缩';

  @override
  String get activitySpanZero => '0 秒';

  @override
  String get activitySpanTiny => '<0.1 秒';

  @override
  String activityUsageContextSemantics(String percent) {
    return '上下文已用 $percent，查看用量';
  }

  @override
  String activityUsageSystemTokens(String tokens) {
    return '系统 $tokens';
  }

  @override
  String activityUsageToolTokens(String tokens) {
    return '工具 $tokens';
  }

  @override
  String activityUsageMessageTokens(String tokens) {
    return '消息 $tokens';
  }

  @override
  String activityUsageTurns(int count) {
    return '共 $count 轮';
  }

  @override
  String activityUsageCacheWriteTokens(String tokens) {
    return '写入缓存 $tokens';
  }

  @override
  String activitySummaryCommands(int count) {
    return '执行 $count 条命令';
  }

  @override
  String activitySummaryEditedFiles(int count) {
    return '改了 $count 个文件';
  }

  @override
  String activitySummaryReadFiles(int count) {
    return '读了 $count 个文件';
  }

  @override
  String activitySummarySearches(int count) {
    return '搜索 $count 次';
  }

  @override
  String activitySummaryWeb(int count) {
    return '联网 $count 次';
  }

  @override
  String activitySummarySubagents(int count) {
    return '调用子代理 $count 次';
  }

  @override
  String activitySummaryOther(int count) {
    return '其他工具 $count 次';
  }

  @override
  String activitySummaryTotal(int count) {
    return '使用了 $count 个工具';
  }

  @override
  String activityDiffBlockMarker(int index, int total) {
    return '@@ 第 $index/$total 处修改 @@';
  }

  @override
  String activityDiffEditMarker(int index, int total) {
    return '第 $index 次修改（共 $total 次）';
  }

  @override
  String activityTraceSpanSemantics(String title, String detail, String duration) {
    return '$title $detail，用时 $duration';
  }

  @override
  String activityTraceGroupSemantics(String label, String duration) {
    return '$label，用时 $duration';
  }

  @override
  String activityTraceEstimatedCost(String cost) {
    return '$cost（按官方单价估算）';
  }

  @override
  String activityTraceReasoningTokens(String tokens) {
    return '其中推理 $tokens';
  }

  @override
  String activityStepPosition(int turn, Object step) {
    return '第 $turn 轮，第 $step 步';
  }

  @override
  String activityStepTokenSpeed(String speed) {
    return '$speed tokens/秒';
  }

  @override
  String activityStepRetryCount(int count) {
    return '$count 次';
  }

  @override
  String activityStepTruncated(String text, int count) {
    return '$text\n…（仅展示前 ${count}k 字，点复制看全文）';
  }

  @override
  String activityStepLiveElapsed(String elapsed, String suffix) {
    return '$elapsed，进行中$suffix';
  }

  @override
  String activityStepCopySection(String title) {
    return '复制$title';
  }

  @override
  String activityStepCopiedSection(String title) {
    return '已复制$title';
  }

  @override
  String activitySlashDescriptionArgs(String description) {
    return '$description，输入参数后发送';
  }

  @override
  String activitySpanSecondsText(String seconds) {
    return '$seconds 秒';
  }

  @override
  String activitySpanSeconds(int seconds) {
    return '$seconds 秒';
  }

  @override
  String activitySpanMinutesSeconds(int minutes, String seconds) {
    return '$minutes 分 $seconds 秒';
  }

  @override
  String activitySpanHoursMinutes(int hours, String minutes) {
    return '$hours 小时 $minutes 分';
  }

  @override
  String activityCostUnderCent(String symbol) {
    return '不到 ${symbol}0.01';
  }

  @override
  String activityCostApprox(String symbol, String amount) {
    return '约 $symbol$amount';
  }

  @override
  String activitySpanRetries(int count) {
    return '重试 $count 次';
  }

  @override
  String activitySpanToolCalls(int count) {
    return '决定调用 $count 个工具';
  }

  @override
  String activityRunningItems(int count) {
    return '等 $count 项';
  }

  @override
  String activityRetryAttempt(int count) {
    return '第 $count 次';
  }

  @override
  String activityDiffFileCount(int count) {
    return '$count 个文件';
  }

  @override
  String activityDiffFileSemantics(String path, int added, int removed) {
    return '$path，新增 $added 行，删除 $removed 行';
  }

  @override
  String activityDiffEditNumber(int edit) {
    return '第 $edit 次修改';
  }

  @override
  String activityDiffHunkNumber(int index) {
    return '第 $index 处';
  }

  @override
  String activityDiffFromLine(int line) {
    return '第 $line 行起';
  }

  @override
  String activityDiffEditCount(int count) {
    return '修改 $count 次';
  }

  @override
  String activityLunarZodiac(String animal) {
    return '$animal年大吉';
  }

  @override
  String activityReminderHours(int hours) {
    return '已经连续干了 $hours 小时，歇会儿？';
  }

  @override
  String get activityStepModelRequest => '一次模型请求';

  @override
  String activityStepModelRequestDetail(String detail) {
    return '一次模型请求，$detail';
  }

  @override
  String activityUsageEstimatedCost(String symbol, String amount) {
    return '约 $symbol$amount';
  }

  @override
  String activitySlashCommandSemantics(String label, String name) {
    return '$label，/$name';
  }

  @override
  String get activityQuotaTitle => '订阅额度';

  @override
  String get activityQuotaRefresh => '刷新额度';

  @override
  String get activityQuotaPermissionDenied => '当前账号没有查看订阅额度的权限。';

  @override
  String get activityQuotaAuthError => '暂时无法验证授权，请重新登录订阅账号。';

  @override
  String get activityQuotaNetworkError => '网络连接失败，请稍后重试';

  @override
  String get activityQuotaRateLimited => '查询过于频繁，请稍后重试';

  @override
  String get activityQuotaLoading => '正在查询订阅额度…';

  @override
  String get activityQuotaUnavailable => '没有查到额度，请稍后重试。';

  @override
  String get activityQuotaUnsupported => '当前主机不支持查询订阅额度。';

  @override
  String get activityQuotaSignedOut => '请先登录订阅账号。';

  @override
  String get activityQuotaPrimary => '主要额度';

  @override
  String get activityQuotaSecondary => '次要额度';

  @override
  String get activityQuotaFiveHour => '5 小时';

  @override
  String get activityQuotaSevenDay => '7 天';

  @override
  String get activityQuotaSevenDaySonnet => '7 天，Sonnet';

  @override
  String get activityQuotaSevenDayOpus => '7 天，Opus';

  @override
  String activityQuotaUsed(String value) {
    return '已使用 $value';
  }

  @override
  String activityQuotaReset(String time) {
    return '重置时间：$time';
  }

  @override
  String get activityToolListSeparator => '、';

  @override
  String get activityTipTapTrace => '点一下进度条，查看本轮做了哪些事。';

  @override
  String get activityTipHoldSpeed => '长按进度条，查看回复生成速度。';

  @override
  String get activityTipSteer => 'AI 正在处理任务时，也可以直接发消息补充要求。';

  @override
  String get activityTipSendModes => '长按发送键，选择排队发送或中断当前任务。';

  @override
  String get activityTipSlash => '输入 / 呼出全部快捷指令';

  @override
  String get activityTipMention => '输入 @ 可引用文件或旧对话';

  @override
  String get activityTipCompact => '发 /compact 可压缩当前上下文';

  @override
  String get activityTipPlan => '发 /plan 切换先规划再动手模式';

  @override
  String get activityTipGoal => '发送 /goal 可以设置本次任务的目标。';

  @override
  String get activityTipExport => '发送 /export 可以导出对话。';

  @override
  String get activityTipSwipePanel => '在聊天页向左滑，打开信息和快捷面板。';

  @override
  String get activityTipHoldSettings => '长按设置齿轮，直接搜设置项';

  @override
  String get activityTipFork => '长按回复，可分叉或重新回答';

  @override
  String get activityTipEditResend => '长按已发消息，可编辑后重发';

  @override
  String get activityTipShareReplay => '打开分享的对话链接，可以回放或继续这段对话。';

  @override
  String get activityTipArchiveRestore => '已归档对话能在搜索里找回';

  @override
  String get activityTipWebMode => '可随时切到完整 DSH 网页模式';

  @override
  String get activityTipRemoteHosts => '能连电脑 DSH Remote 或 SSH';

  @override
  String get activityTipAllFeatures => '对话列表底部圆键直达全部功能';

  @override
  String get activityTipSchedules => '定时任务能让 AI 按时自动干活';

  @override
  String get activityTipAndroidPhoneControl => '授权手机操控后，AI 可以按你的要求点击、滑动和输入。';

  @override
  String get activityTipIosLiveActivity => '开启实时活动，灵动岛能看进度';

  @override
  String get activityTipIosLinux => '本机引擎可装 Alpine Linux 环境';

  @override
  String get activityTipIosPhoneControl => '手机操控支持本机开发者连接';

  @override
  String get activityTipOhosSystemActions => '开启系统操作，可帮开应用设日程';

  @override
  String get activityTipOhosLinux => '设置可开 Linux 环境，跑命令行';

  @override
  String get androidShellTitle => 'Android Shell';

  @override
  String get androidShellEntryHint => '让 AI 经你确认后执行 Android 命令，默认关闭。';

  @override
  String get androidShellSubtitle => '经 Shizuku 或自连 ADB 执行本机 Android 系统命令（独立于 Ubuntu 里的 bash）。';

  @override
  String get androidShellEnable => '允许 Android Shell';

  @override
  String get androidShellEnableHint => '独立开关，不随不打扰模式或屏幕免确认联动。\n\n仅新增 Android 命令通道，不影响 Ubuntu 的 bash / run_code，可同时使用。';

  @override
  String get androidShellConfirmationNote => '每条命令执行前都会询问。命令可能修改系统设置或文件。';

  @override
  String get androidShellMasterOff => '先在上一页打开「手机操控」。';

  @override
  String get androidShellRiskTitle => '允许执行 Android 系统命令？';

  @override
  String get androidShellRiskBody => '按所选通道的实际 UID 执行，可改应用、系统设置和共享文件，不受屏幕应用名单完整保护。\n\n每条命令仍需原生确认，请只放行可信命令。';

  @override
  String get androidShellRiskAction => '允许 Android Shell';

  @override
  String get androidShellBackend => '连接方式';

  @override
  String get androidShellDetails => '详情';

  @override
  String get androidShellReady => '已连接';

  @override
  String get androidShellShizukuHint => '使用已启动的 Shizuku（需单独授权），不要求 Android 14、无障碍或不打扰模式。';

  @override
  String get androidShellAdb => '自连 ADB';

  @override
  String get androidShellAdbHint => '连本机无线调试，用 App 私有 ADB 身份，不连其他设备。';

  @override
  String get androidShellInstalled => 'Shizuku 已安装';

  @override
  String get androidShellRunning => 'Shizuku 正在运行';

  @override
  String get androidShellGranted => 'Shizuku 已授权';

  @override
  String get androidShellPaired => 'ADB 已配对';

  @override
  String get androidShellConnected => 'ADB 已连接';

  @override
  String get androidShellAuthorize => '申请 Shizuku 授权';

  @override
  String get androidShellAuthorizeHint => '先安装并启动 Shizuku，再点此授权 dsh-Go；打开或刷新本页不会自动弹窗。';

  @override
  String get androidShellStatus => '执行状态';

  @override
  String get androidShellUid => '实际 UID';

  @override
  String get androidShellUidUnknown => '尚未报告';

  @override
  String get androidShellRefresh => '刷新状态';

  @override
  String get androidShellStop => '停止 Android Shell';

  @override
  String get androidShellStopHint => '取消当前命令并关闭 Android 命令功能，不影响手机操控。';

  @override
  String get androidShellPairingGuide => '在「开发者选项 → 无线调试」中点「使用配对码配对设备」。配对码仅本次有效，不保存、不写入日志。';

  @override
  String get androidShellStartPairing => '打开配对引导';

  @override
  String get androidShellPair => '输入配对码';

  @override
  String get androidShellPairSubmit => '配对';

  @override
  String get androidShellPairCode => '六位配对码';

  @override
  String get androidShellPairPort => '配对端口（可选）';

  @override
  String get androidShellPairPortHint => '填配对弹窗里的端口（非无线调试主页的连接端口），留空则自动发现。';

  @override
  String get androidShellConnect => '连接 ADB';

  @override
  String get androidShellConnectChannel => '连接所选通道';

  @override
  String get androidShellConnectPort => '连接端口（可选）';

  @override
  String get androidShellConnectPortHint => '填无线调试主页「IP 地址和端口」里的端口（非配对端口）。仅连本机，留空则自动发现。';

  @override
  String androidShellErrorCode(String code) {
    return '错误码：$code';
  }

  @override
  String androidShellLimits(int seconds, int bytes) {
    return '单次最长 $seconds 秒，输出最多 $bytes 字节';
  }

  @override
  String get androidShellErrorDisabled => 'Android Shell 已关闭。';

  @override
  String get androidShellErrorNotConnected => '当前连接尚未建立。请连接后再试。';

  @override
  String get androidShellErrorShizukuMissing => '请先安装 Shizuku。';

  @override
  String get androidShellErrorShizukuStopped => '请先启动 Shizuku，再刷新状态。';

  @override
  String get androidShellErrorPermissionRequired => 'Shizuku 尚未授权。请查看授权弹窗或授权列表。';

  @override
  String get androidShellErrorAdbNotPaired => '请先完成本机无线调试配对，再连接 ADB。';

  @override
  String get androidShellErrorConnectFailed => '连接失败。请核对所选通道和无线调试连接端口后重试。';

  @override
  String get androidShellErrorIdentityChanged => '连接身份已变化。请先停止 Android 命令功能，再重新授权或连接。';

  @override
  String get androidShellErrorHelperStartFailed => '执行命令所需的服务未启动，命令没有运行。请检查连接后重试。';

  @override
  String get androidShellErrorBusy => '有操作正在进行，请稍后重试或先停止 Android Shell。';

  @override
  String get androidShellErrorInvalidArguments => '格式不对：配对码需为 6 位数字，端口范围 1–65535。';

  @override
  String get androidShellErrorCancelled => '操作已取消。';

  @override
  String get androidShellErrorTimeout => '等待结果超时。命令可能已经运行，请先检查结果，避免重复执行。';

  @override
  String get androidShellErrorConfirmationDenied => '未获准执行命令。';

  @override
  String get androidShellErrorCleanupFailed => '未能清理当前命令。请再次尝试停止，确认停止前不要发送新命令。';

  @override
  String get androidShellErrorLocked => '手机已锁定，请解锁后重试。';

  @override
  String get androidShellErrorConfirmationUnavailable => '无法显示确认提示。请回到 DSH Go 并检查通知权限。';

  @override
  String get androidShellErrorTransportLost => '连接已断开。已发出的命令可能仍执行，请检查结果后再决定是否重试。';

  @override
  String get androidShellErrorProtocolMismatch => '当前版本不支持此 Shell 协议，请更新 App。';

  @override
  String get androidShellErrorNativeUnavailable => '此版本不支持 Android 命令功能。';

  @override
  String get androidShellErrorInvalidResponse => '未能读取当前状态。请刷新；如果仍失败，请检查更新。';

  @override
  String get androidShellErrorStopped => '本轮操作已结束或暂停。请重新开启 Android 命令功能后再试。';

  @override
  String get androidShellErrorStopFailed => '未确认已停止，请刷新状态并重试停止。';

  @override
  String get androidShellErrorUnknown => '无法确认命令结果。请先检查手机或文件是否已发生变化，避免重复执行。';

  @override
  String get androidBackgroundProtectionTitle => '增强保活';

  @override
  String get androidBackgroundProtectionAudioHint => '本机任务在后台运行时播放静音音频，减少被系统暂停的情况，可能增加耗电。';

  @override
  String get androidBackgroundProtectionLocationHint => '借粗略定位保活，略增耗电，不存也不发坐标。关闭只停定位，不撤回系统权限。';

  @override
  String get androidBackgroundProtectionNeedsLocation => '还没给位置权限。点此去系统设置 ›「权限」里打开。';

  @override
  String get androidBackgroundProtectionNeedsAlways => '后台定位还没生效。点此去系统设置 ›「权限」将位置改为「始终允许」。';

  @override
  String get backgroundProtectionDescription => '默认关闭。只有本机任务在后台运行时才生效，不能保证任务不被系统暂停。';

  @override
  String get backgroundProtectionAudio => '静音音频保护';

  @override
  String get backgroundProtectionAudioHint => '本机任务在后台运行时播放静音音频，可能增加耗电；不影响录音、通话和朗读。';

  @override
  String get backgroundProtectionLocation => '后台定位保护';

  @override
  String get backgroundProtectionLocationHint => '需「始终允许」位置权限，会增加耗电并涉及位置隐私，但绝不保存坐标。';

  @override
  String get backgroundProtectionTask => '连续任务保护';

  @override
  String get backgroundProtectionTaskHint => '本机任务运行时向系统申请延长后台运行时间。是否允许取决于系统版本和设置。';

  @override
  String get backgroundProtectionStatus => '当前状态';

  @override
  String get backgroundProtectionOff => '未开启增强保护';

  @override
  String get backgroundProtectionReady => '已开启，待命中（有本机任务切后台时自动启动）。';

  @override
  String get backgroundProtectionAudioActive => '静音音频保护正在运行';

  @override
  String get backgroundProtectionLocationActive => '后台定位保护正在运行';

  @override
  String get backgroundProtectionBothActive => '静音音频与后台定位保护正在运行';

  @override
  String get backgroundProtectionTaskActive => '系统连续任务保护正在运行';

  @override
  String get backgroundProtectionLocationRestricted => '系统限制了定位权限，无法开启。长任务建议留前台或用远程主机。';

  @override
  String get backgroundProtectionNeedsAlways => '定位保护还没生效。点此去系统设置将位置改为「始终允许」。';

  @override
  String get backgroundProtectionLocationServicesOff => '系统定位开关没开，点此去检查。';

  @override
  String get backgroundProtectionTaskUnavailable => '当前版本不支持系统连续任务。长任务建议留前台或用远程主机。';

  @override
  String get backgroundProtectionUnavailable => '保活暂不可用，回 App 再试；长任务建议留前台或用远程主机。';

  @override
  String get backgroundProtectionCleanup => '上次后台保护正在收尾，稍等片刻。';

  @override
  String get backgroundProtectionUpdateFailed => '后台保护更新失败，请查看状态后重试。';

  @override
  String get botsFolderGone => '文件夹已不存在';

  @override
  String get botsFolderReadFailed => '无法读取文件夹';

  @override
  String get botsFolderOpenFailed => '无法打开文件夹';

  @override
  String botsFolderCount(int count) {
    return '$count 个文件夹';
  }

  @override
  String get botsWorkingFolder => '工作目录';

  @override
  String get botsFolderTeamDefault => '团队工作区';

  @override
  String get botsFolderRoomDefault => '各 Bot 的工作目录';

  @override
  String get botsFolderHint => '目录位于当前连接的主机上。';

  @override
  String get botsFolderCurrent => '当前目录';

  @override
  String get botsFolderUnavailable => '连接或目录已更改，请重新打开。';

  @override
  String get botsFolderNoChoices => '主机上没有其他目录。';

  @override
  String get botsFolderConfirm => '使用此工作目录？';

  @override
  String get botsFolderRefused => '无法使用此目录。目录可能已被删除、受保护或没有访问权限。请重试或选择其他目录。';

  @override
  String botsChildCount(int count) {
    return '$count 个下级代理';
  }

  @override
  String get botsCurrentChat => '当前对话';

  @override
  String botsSubagentCount(int count) {
    return '$count 个子代理';
  }

  @override
  String botsRunningCount(int count) {
    return '$count 个运行中';
  }

  @override
  String botsFailedCount(int count) {
    return '$count 个出错';
  }

  @override
  String botsNestedCount(int count) {
    return '含 $count 个下级代理';
  }

  @override
  String botsBackToParent(String title) {
    return '返回「$title」';
  }

  @override
  String botsTeamMemberCount(int count) {
    return '智能体团队，$count 位成员';
  }

  @override
  String get botsAgentTeam => '智能体团队';

  @override
  String botsSubagentRunningCount(int count, int running) {
    return '$count 个子代理，$running 个运行中';
  }

  @override
  String get botsSubagents => '子代理';

  @override
  String get botsNoSubagents => '暂无子代理';

  @override
  String get botsOpenChatFirst => '请先打开一个对话';

  @override
  String get botsTeamReadFailed => '无法加载团队信息';

  @override
  String get botsNoTeamOnHost => '当前主机没有智能体团队';

  @override
  String get botsTeamNotEnabled => '智能体团队未开启';

  @override
  String get botsTeamDescription => '多个智能体可分工处理任务，在同一块任务板上更新进度。';

  @override
  String get botsTeamEnabling => '正在开启…';

  @override
  String get botsTeamEnable => '开启团队';

  @override
  String botsMembersWorking(int count) {
    return '$count 位成员在工作';
  }

  @override
  String get botsTeamStandby => '所有成员均空闲';

  @override
  String get botsMembers => '成员';

  @override
  String get botsTasks => '任务';

  @override
  String get botsTeamRecordUnreadable => '有一条团队记录无法读取';

  @override
  String get botsMessages => '消息';

  @override
  String get botsOwner => '负责人';

  @override
  String get botsTeamCreateHint => '在对话中让 AI 组建团队';

  @override
  String get botsCurrent => '当前';

  @override
  String get botsNoTasks => '还没有任务';

  @override
  String get botsTodo => '待办';

  @override
  String get botsUnassigned => '未分配';

  @override
  String botsTaskWaitingFor(String dependencies) {
    return '等待 $dependencies';
  }

  @override
  String get botsWriteOverlap => '写入范围有重叠';

  @override
  String get botsWaitingDependencies => '等待前置任务';

  @override
  String get botsReadyToStart => '可开始';

  @override
  String get botsTaskId => '编号';

  @override
  String get botsDependencies => '前置任务';

  @override
  String get botsWriteScopes => '写入范围';

  @override
  String get botsMessagesReadFailed => '无法加载消息';

  @override
  String get botsNoMemberMessages => '暂无成员间的消息';

  @override
  String get botsMessagesIncomplete => '部分成员的消息加载失败，点按重试';

  @override
  String botsDateTime(String date, String time) {
    return '$date $time';
  }

  @override
  String get botsViewDetails => '查看详情';

  @override
  String get botsAdmin => '管理员';

  @override
  String get botsFullTextChanged => '当前对话已更改';

  @override
  String get botsFullTextReopen => '请重新打开这条消息';

  @override
  String get botsFullTextReadFailed => '无法加载完整内容';

  @override
  String get botsShowAll => '显示全部';

  @override
  String get botsImagePlaceholder => '［图片］';

  @override
  String get botsSending => '发送中';

  @override
  String get botsWriteOwn => '自行填写';

  @override
  String get botsSubmit => '提交';

  @override
  String botsChooseModelFor(String name) {
    return '为 $name 选择模型';
  }

  @override
  String get botsModelGreeting => '选好模型后，Bot 会发送问候消息。';

  @override
  String get botsChooseModel => '选择模型';

  @override
  String get botsSkipAnswer => '跳过回答';

  @override
  String get botsBotGone => '此 Bot 已不存在';

  @override
  String get botsWaitingModel => '等待选择模型';

  @override
  String get botsThinking => '正在思考';

  @override
  String get botsMainBot => '主 Bot';

  @override
  String get botsIdle => '空闲';

  @override
  String get botsAnsweredQuestion => '已回答 Bot 的问题';

  @override
  String get botsEarlierMessages => '更早的消息';

  @override
  String botsComposerHint(String name) {
    return '给 $name 发消息…';
  }

  @override
  String botsDeleteNamed(String name) {
    return '删除「$name」？';
  }

  @override
  String get botsDeleteBotBody => '对话会保留，记忆将归档。';

  @override
  String get botsTokensToday => '近 24 小时用量（tokens）';

  @override
  String get botsMemoryUnit => '条记忆';

  @override
  String get botsRoomUnit => '个群聊';

  @override
  String get botsProfile => '资料';

  @override
  String get botsModel => '模型';

  @override
  String get botsBotName => '名称';

  @override
  String get botsRole => '角色';

  @override
  String get botsWriterExample => '例如：写作助手';

  @override
  String get botsInstructions => '说明';

  @override
  String get botsInstructionsHint => '描述 Bot 的工作方式';

  @override
  String get botsColor => '颜色';

  @override
  String get botsUsage => '用量';

  @override
  String get botsUsageScanning => '正在统计历史对话，数据将陆续更新。';

  @override
  String get botsUsageRefresh => '刷新';

  @override
  String get botsToday => '近 24 小时';

  @override
  String get botsLastWeek => '近 7 天';

  @override
  String get botsLastMonth => '近 30 天';

  @override
  String botsMonthCalls(int count) {
    return '近 30 天，$count 次调用';
  }

  @override
  String get botsFullRecord => '完整记录';

  @override
  String get botsEveryToolCall => '查看每次工具调用';

  @override
  String get botsUnsetMain => '取消主 Bot';

  @override
  String get botsSetMain => '设为主 Bot';

  @override
  String get botsDeleteBot => '删除 Bot';

  @override
  String get botsEffortOff => '不思考';

  @override
  String get botsEffortMinimal => '极少';

  @override
  String get botsEffortLow => '低';

  @override
  String get botsEffortMedium => '中';

  @override
  String get botsEffortHigh => '高';

  @override
  String get botsEffortMax => '最高';

  @override
  String botsNamedRecord(String name) {
    return '$name，完整记录';
  }

  @override
  String get botsOrganizingNotes => '正在整理笔记';

  @override
  String get botsToolRun => '运行命令';

  @override
  String get botsToolRead => '查看文件';

  @override
  String get botsToolEdit => '修改文件';

  @override
  String get botsToolSearch => '联网搜索';

  @override
  String get botsToolBrowse => '浏览网页';

  @override
  String get botsToolMessage => '联系其他 Bot';

  @override
  String get botsToolGroup => '发送群聊消息';

  @override
  String get botsToolMemory => '整理记忆';

  @override
  String get botsToolRecall => '查看记录';

  @override
  String get botsToolTeam => '协调团队';

  @override
  String get botsToolAsk => '准备提问';

  @override
  String get botsToolWork => '执行任务';

  @override
  String get botsJustNow => '刚刚';

  @override
  String botsCountHundredMillion(String value) {
    return '$value 亿';
  }

  @override
  String botsCountTenThousand(String value) {
    return '$value 万';
  }

  @override
  String get botsModelNotSelected => '未选择';

  @override
  String botsYourPreview(String preview) {
    return '你：$preview';
  }

  @override
  String botsEventWorking(String name) {
    return '$name 开始执行任务';
  }

  @override
  String botsEventApproval(String name) {
    return '$name 正在等待你的批准';
  }

  @override
  String botsEventDone(String name) {
    return '$name 已完成任务';
  }

  @override
  String botsEventStopped(String name) {
    return '你已停止 $name 的任务';
  }

  @override
  String botsEventFailed(String name) {
    return '$name 回复失败';
  }

  @override
  String botsEventMissed(String name) {
    return '$name 回复超时';
  }

  @override
  String botsEventLookup(String name) {
    return '$name 查看了自己的对话记录';
  }

  @override
  String botsEventLookupQuery(String name, String query) {
    return '$name 在自己的对话中搜索了「$query」';
  }

  @override
  String botsEventResumed(String name) {
    return '$name 在重启后继续执行任务';
  }

  @override
  String botsEventCut(String name) {
    return '又一次重启中断了 $name 的任务，任务已停止';
  }

  @override
  String get botsAutomation => '定时任务';

  @override
  String botsAutomationText(String text) {
    return '定时任务：$text';
  }

  @override
  String get botsOtherBot => '其他 Bot';

  @override
  String botsMessageFrom(String name) {
    return '来自 $name 的消息';
  }

  @override
  String botsEventReplied(String name) {
    return '$name 回复了';
  }

  @override
  String get botsGroupReplied => '群聊有新回复';

  @override
  String botsNamedGroupReplied(String name) {
    return '「$name」有新回复';
  }

  @override
  String botsEventCalledStop(String name) {
    return '$name 已停止任务';
  }

  @override
  String get botsChooseMember => '选择成员';

  @override
  String get botsMentionMember => '提到成员';

  @override
  String get botsRelayUnavailable => '中转连接不支持 Bot';

  @override
  String get botsUseSsh => '请通过 SSH 连接此电脑';

  @override
  String get botsTeamLoadFailed => '无法加载 Bot 团队';

  @override
  String botsBotCount(int count) {
    return '$count 个 Bot';
  }

  @override
  String botsRoomCount(int count) {
    return '$count 个群聊';
  }

  @override
  String get botsNewBot => '新建 Bot';

  @override
  String get botsGroupChat => '群聊';

  @override
  String get botsNewGroup => '新建群聊';

  @override
  String get botsDuplicateCreated => '已复制，列表稍后更新。';

  @override
  String get botsDuplicate => '复制 Bot';

  @override
  String get botsDuplicateHint => '沿用设置，不复制对话和记忆';

  @override
  String botsDuplicateNamed(String name) {
    return '复制 $name？';
  }

  @override
  String get botsDuplicateBody => '新 Bot 将沿用原有职责、指令和模型设置，不复制对话和个人记忆。主机会为它分配名称。模型可用时，新 Bot 会发送问候消息。';

  @override
  String get botsChooseModelStart => '选择模型以开始对话';

  @override
  String get botsNoChats => '还没有对话';

  @override
  String botsUnreadCount(int count) {
    return '$count 条未读';
  }

  @override
  String get botsMainTag => '主';

  @override
  String get botsMemberNeedsApproval => '有成员正在等待你的批准';

  @override
  String botsNamedWorking(String name) {
    return '$name 正在执行任务';
  }

  @override
  String botsNamesWorking(String names) {
    return '$names 正在执行任务';
  }

  @override
  String botsMemberCount(int count) {
    return '$count 位成员';
  }

  @override
  String get botsInstall => '安装 DS Bot';

  @override
  String get botsInstalling => '正在安装';

  @override
  String get botsMemory => '记忆';

  @override
  String get botsEditMemory => '编辑记忆';

  @override
  String get botsAddMemory => '添加记忆';

  @override
  String get botsMemoryReplyExample => '例如：回复尽量简短';

  @override
  String get botsMemoryDraftExample => '例如：周五前提交初稿';

  @override
  String botsMemoryCount(int count) {
    return '记忆，$count';
  }

  @override
  String get botsMemoryReadFailed => '无法加载记忆';

  @override
  String get botsSummary => '概要';

  @override
  String get botsNoMemory => '还没有记忆';

  @override
  String get botsTeam => '团队';

  @override
  String get botsSelf => '自己';

  @override
  String get botsWrittenByYou => '你添加的';

  @override
  String get botsNameRequired => '输入名称';

  @override
  String get botsRoleHint => '简要介绍 Bot 的职责';

  @override
  String get botsNewInstructionsHint => '说明工作步骤和注意事项';

  @override
  String get botsAppearance => '外观';

  @override
  String get botsCreating => '正在创建';

  @override
  String get botsGroupNameOptional => '群名（可选）';

  @override
  String botsMembersSelected(int count) {
    return '成员，已选 $count';
  }

  @override
  String get botsPickTwoBots => '请至少选择两个 Bot';

  @override
  String get botsFullText => '全文';

  @override
  String botsTextPartial(String count) {
    return '仅显示前 $count 个字符';
  }

  @override
  String get botsTextCompletenessUnknown => '无法确认是否为完整内容';

  @override
  String get botsRoomGone => '此群聊已不存在';

  @override
  String botsNamedSpeaking(String name) {
    return '$name 正在发言';
  }

  @override
  String botsNamedActivity(String name, String activity) {
    return '$name $activity';
  }

  @override
  String get botsWorking => '正在执行任务';

  @override
  String get botsDiscussing => '正在讨论';

  @override
  String get botsTyping => '正在输入';

  @override
  String get botsGroupComposerHint => '发送群消息…';

  @override
  String get botsDecline => '拒绝';

  @override
  String get botsAllowOnce => '允许本次';

  @override
  String get botsPrivateChat => '私聊';

  @override
  String get botsSetAdmin => '设为管理员';

  @override
  String get botsRemoveMember => '移出群聊';

  @override
  String get botsDeleteRoomBody => '群聊记录会保留，群记忆将归档。';

  @override
  String botsNamedAdmin(String name) {
    return '管理员 $name';
  }

  @override
  String botsRoomWorkingCount(int count) {
    return '$count 位成员正在执行任务';
  }

  @override
  String botsMembersCountTitle(int count) {
    return '成员，$count';
  }

  @override
  String get botsStopMember => '停止';

  @override
  String get botsAddMember => '添加成员';

  @override
  String get botsWhoAnswers => '回复顺序';

  @override
  String get botsAdminFirst => '管理员先回复';

  @override
  String get botsEveryoneInTurn => '全员轮流回复';

  @override
  String get botsGroupName => '群名';

  @override
  String get botsGroupNotice => '群公告';

  @override
  String get botsGroupNoticeHint => '每位成员发言前都会看到群公告';

  @override
  String get botsDeleteGroup => '删除群聊';

  @override
  String get botsDiscardTitle => '放弃修改？';

  @override
  String get botsKeepEditing => '继续编辑';

  @override
  String get botsDiscard => '放弃';

  @override
  String get botsProgress => '进度';

  @override
  String get botsGlyphRun => '运行';

  @override
  String get botsGlyphJobOutput => '查看后台任务';

  @override
  String get botsGlyphJobs => '后台任务';

  @override
  String get botsGlyphStopJob => '停止后台任务';

  @override
  String get botsGlyphRead => '读取';

  @override
  String get botsGlyphImage => '查看图片';

  @override
  String get botsGlyphDeliver => '交付文件';

  @override
  String get botsGlyphWrite => '写入';

  @override
  String get botsGlyphSearch => '搜索';

  @override
  String get botsGlyphFindFiles => '查找文件';

  @override
  String get botsGlyphOpenWeb => '打开网页';

  @override
  String get botsGlyphMessageAgent => '向子代理发送消息';

  @override
  String get botsGlyphInterruptAgent => '中断子代理';

  @override
  String get botsGlyphListModels => '列出子代理模型';

  @override
  String get botsGlyphWorkflow => '工作流';

  @override
  String get botsGlyphLoop => '循环任务';

  @override
  String get botsGlyphSkill => '使用技能';

  @override
  String get botsGlyphTodo => '更新待办';

  @override
  String get botsGlyphSetGoal => '设定目标';

  @override
  String get botsGlyphViewGoal => '查看目标';

  @override
  String get botsGlyphUpdateGoal => '更新目标';

  @override
  String get botsGlyphAsk => '提问';

  @override
  String get botsFiles => '文件';

  @override
  String get botsEmptyCell => '（空）';

  @override
  String botsYesterdayTime(String time) {
    return '昨天 $time';
  }

  @override
  String get botsOutsideWorkspace => '不在工作区内';

  @override
  String get botsNotFolder => '请选择文件夹';

  @override
  String get botsChatNotFound => '找不到此对话';

  @override
  String get botsBrowseUnsupported => '当前连接不支持浏览文件';

  @override
  String get botsWorkspace => '工作区';

  @override
  String get botsSearchFiles => '搜索文件';

  @override
  String get botsGoUp => '返回上一级';

  @override
  String get botsEmptyFolder => '空文件夹';

  @override
  String botsFileCount(int count) {
    return '$count 个文件';
  }

  @override
  String botsTruncatedItems(int count) {
    return '仅显示前 $count 项';
  }

  @override
  String get botsMoreActions => '更多操作';

  @override
  String get botsSearchFailed => '搜索失败';

  @override
  String get botsNoResults => '未找到匹配项';

  @override
  String get botsCopyPath => '复制路径';

  @override
  String get botsKeyEsc => '发送 Esc';

  @override
  String get botsKeyTab => '发送 Tab';

  @override
  String get botsKeyLeft => '左';

  @override
  String get botsKeyUp => '上';

  @override
  String get botsKeyDown => '下';

  @override
  String get botsKeyRight => '右';

  @override
  String get botsKeyPipe => '竖线';

  @override
  String get botsKeyTilde => '波浪号';

  @override
  String get botsKeySlash => '斜杠';

  @override
  String get botsKeyDash => '短横线';

  @override
  String get botsTerminal => '终端';

  @override
  String get botsTerminalShowKeyboard => '显示键盘';

  @override
  String get botsTerminalRename => '重命名终端';

  @override
  String get botsTerminalName => '终端名称';

  @override
  String get botsTerminalRenameFailed => '重命名失败';

  @override
  String botsTerminalCloseNamed(String title) {
    return '关闭「$title」？';
  }

  @override
  String get botsTerminalCloseBody => '关闭终端将结束其中运行的进程。';

  @override
  String get botsTerminalUnsupported => '当前连接不支持终端';

  @override
  String get botsTerminalSupportedHosts => '可在本机、SSH 主机或通过 Remote 连接的电脑上使用';

  @override
  String get botsTerminalOpening => '正在打开终端…';

  @override
  String get botsTerminalNone => '没有打开的终端';

  @override
  String get botsTerminalNew => '新建终端';

  @override
  String get botsTerminalClose => '关闭终端';

  @override
  String get botsTerminalChooseShell => '选择 Shell';

  @override
  String get botsTerminalShellFailed => '无法读取 Shell 列表';

  @override
  String get botsTerminalReading => '正在读取…';

  @override
  String get botsTerminalDefaultShell => '默认 Shell';

  @override
  String get botsTerminalOtherDevice => '其他设备正在输入';

  @override
  String get botsTerminalTakeOver => '接管';

  @override
  String get botsTerminalStarting => '正在启动…';

  @override
  String get botsTerminalConnecting => '正在连接…';

  @override
  String get botsTerminalDisconnected => '连接已断开';

  @override
  String get botsTerminalReconnect => '重新连接';

  @override
  String get botsTerminalEnded => '已结束';

  @override
  String botsTerminalExitCode(int code) {
    return '已结束，退出码 $code';
  }

  @override
  String get botsTerminalGone => '此终端已不存在';

  @override
  String get botsTerminalLimit => '请先关闭不使用的终端';

  @override
  String get botsToolWorkingRun => '正在运行命令';

  @override
  String botsToolApprovalRun(String name) {
    return '$name 请求运行命令';
  }

  @override
  String get botsToolWorkingRead => '正在查看文件';

  @override
  String botsToolApprovalRead(String name) {
    return '$name 请求查看文件';
  }

  @override
  String get botsToolWorkingEdit => '正在修改文件';

  @override
  String botsToolApprovalEdit(String name) {
    return '$name 请求修改文件';
  }

  @override
  String get botsToolWorkingSearch => '正在联网搜索';

  @override
  String botsToolApprovalSearch(String name) {
    return '$name 请求联网搜索';
  }

  @override
  String get botsToolWorkingBrowse => '正在浏览网页';

  @override
  String botsToolApprovalBrowse(String name) {
    return '$name 请求浏览网页';
  }

  @override
  String get botsToolWorkingMessage => '正在联系其他 Bot';

  @override
  String botsToolApprovalMessage(String name) {
    return '$name 请求联系其他 Bot';
  }

  @override
  String get botsToolWorkingGroup => '正在发送群聊消息';

  @override
  String botsToolApprovalGroup(String name) {
    return '$name 请求发送群聊消息';
  }

  @override
  String get botsToolWorkingMemory => '正在整理记忆';

  @override
  String botsToolApprovalMemory(String name) {
    return '$name 请求整理记忆';
  }

  @override
  String get botsToolWorkingRecall => '正在查看记录';

  @override
  String botsToolApprovalRecall(String name) {
    return '$name 请求查看记录';
  }

  @override
  String get botsToolWorkingTeam => '正在协调团队';

  @override
  String botsToolApprovalTeam(String name) {
    return '$name 请求协调团队';
  }

  @override
  String get botsToolWorkingAsk => '正在准备提问';

  @override
  String botsToolApprovalAsk(String name) {
    return '$name 请求提问';
  }

  @override
  String get botsToolWorkingWork => '正在执行任务';

  @override
  String botsToolApprovalWork(String name) {
    return '$name 请求执行任务';
  }

  @override
  String get botsEveryone => '所有人';

  @override
  String get botsListSeparator => '，';

  @override
  String get botsNameSeparator => '、';

  @override
  String get botsGlyphSubagent => '子代理';

  @override
  String get botsGlyphWebSearch => '联网搜索';

  @override
  String botsSenderPreview(String name, String preview) {
    return '$name：$preview';
  }

  @override
  String botsAgentSemantics(String title, String state) {
    return '$title，$state';
  }

  @override
  String botsViewMetric(Object label, Object value) {
    return '$label：$value';
  }

  @override
  String get botsEffortXhigh => '超高';

  @override
  String get botsRelayLimit => 'Bot 互相调用次数上限';

  @override
  String get botsRelayLimitHint => '从你上次发言开始计数。Bot 之间的调用达到上限后将暂停。请输入 1–200 的整数，留空则使用默认值。';

  @override
  String botsRelayLimitDefault(int count) {
    return '默认：$count';
  }

  @override
  String get botsRelayLimitInvalid => '请填写 1–200 的整数';

  @override
  String get botsRelayLimitRestore => '恢复默认';

  @override
  String get botsRelayLimitConnectionChanged => '连接已更改，请关闭后重新打开。';

  @override
  String get botsMobileUnsupportedTitle => 'DS Bot 暂不支持手机端';

  @override
  String get botsMobileApiRequired => '可先在网页版中使用';

  @override
  String get botsMobileApiMissing => '手机端暂不支持，可先在网页版中使用';

  @override
  String get botsCreationConnectionChanged => '连接已更改，请重新打开创建页面。';

  @override
  String get botsTeamModeOff => '当前对话未开启团队模式';

  @override
  String get botsTeamModeHint => '开启后，主智能体可以邀请其他智能体分工，并共用任务板。';

  @override
  String get botsTeamModeKept => '之前的成员和任务仍会保留。';

  @override
  String get botsTeamModeOn => '开启团队模式';

  @override
  String get botsTeamModeTurnOff => '关闭团队模式';

  @override
  String get botsTeamModeOffDone => '已关闭团队模式，原有成员和任务均已保留';

  @override
  String get botsTeamModeFailed => '切换失败，请重试';

  @override
  String get botsTeamModeUnsupported => '当前连接不支持切换团队模式';

  @override
  String get brandXiaomi => '小米 / Redmi';

  @override
  String get brandHuawei => '华为';

  @override
  String get brandHonor => '荣耀';

  @override
  String get brandOppo => 'OPPO / 一加 / realme';

  @override
  String get brandSamsung => '三星';

  @override
  String get brandVivoOs => 'vivo / iQOO（OriginOS）';

  @override
  String get brandXiaomiOs => '小米 / Redmi（HyperOS、MIUI）';

  @override
  String get brandHuaweiOs => '华为 / 荣耀（HarmonyOS、MagicOS）';

  @override
  String get brandOppoOs => 'OPPO / 一加 / realme（ColorOS）';

  @override
  String get brandSamsungOs => '三星（One UI）';

  @override
  String get catalogCurrentChat => '当前对话';

  @override
  String get catalogChatDetails => '对话详情';

  @override
  String get catalogChatDetailsSummary => '执行过程、文件改动与任务进度';

  @override
  String get catalogArtifacts => '生成的文件';

  @override
  String get catalogArtifactsSummary => '预览、分享或保存文件';

  @override
  String get catalogFiles => '文件';

  @override
  String get catalogFilesSummary => '浏览与预览';

  @override
  String get catalogTerminal => '终端';

  @override
  String get catalogTerminalSummary => '打开工作区终端';

  @override
  String get catalogExport => '导出对话日志';

  @override
  String get catalogExportSummary => '将日志打包为 ZIP 文件';

  @override
  String get catalogJobs => '后台任务';

  @override
  String get catalogJobsSummary => '查看输出或停止任务';

  @override
  String get catalogPlanGoal => '计划与目标';

  @override
  String get catalogPlanGoalSummary => '目标、计划与待办';

  @override
  String get catalogSkills => '技能';

  @override
  String get catalogSkillsSummary => '在对话中使用技能';

  @override
  String get catalogSubagents => '子代理';

  @override
  String get catalogSubagentsSummary => '查看子代理之间的关系和运行状态';

  @override
  String get catalogReference => '引用文件和对话';

  @override
  String get catalogReferenceSummary => '在输入框中键入 @ 选择引用内容';

  @override
  String get catalogAutomationSection => '自动化';

  @override
  String get catalogSchedules => '自动化任务';

  @override
  String get catalogSchedulesSummary => '设置定时或重复任务';

  @override
  String get catalogPermission => '权限';

  @override
  String get catalogPermissionSummary => '设置哪些操作需要确认';

  @override
  String get catalogAgentPresets => 'Agent 预设';

  @override
  String get catalogModels => '模型';

  @override
  String get catalogModelsSummary => '管理订阅和自定义模型渠道';

  @override
  String get catalogPlugins => '插件';

  @override
  String get catalogPluginsSummary => '管理已安装的插件或浏览插件市场';

  @override
  String get catalogCordisSummary => '插件创建的动态面板';

  @override
  String get catalogAgentTeam => '智能体团队';

  @override
  String get catalogAgentTeamSummary => '成员、任务板与消息';

  @override
  String get catalogCotTranslation => '思考过程翻译';

  @override
  String get catalogCotTranslationSummary => '展开思考过程后，点按「翻译」';

  @override
  String get catalogSearch => '搜索对话';

  @override
  String get catalogSearchSummary => '按标题和正文查找';

  @override
  String get catalogWorkspaces => '工作区';

  @override
  String get catalogWorkspacesSummary => '添加或切换目录';

  @override
  String get catalogPhoneControl => '手机操控';

  @override
  String get catalogPhoneControlSummary => '允许 AI 查看屏幕并操作手机';

  @override
  String get catalogWebSummary => 'DSH 官方界面';

  @override
  String get catalogPluginPanel => '插件面板';

  @override
  String get catalogHostPluginMissing => '当前主机未安装此插件';

  @override
  String get catalogAllFeatures => '全部功能';

  @override
  String get catalogAllFeaturesSubtitle => '浏览对话、工具和设置';

  @override
  String get catalogOpenChatFirst => '请先打开一个对话';

  @override
  String get catalogNoOpenChat => '尚未打开对话';

  @override
  String get catalogOpenChat => '当前打开的对话';

  @override
  String get catalogOpenOrCreateChat => '请打开已有对话或新建对话';

  @override
  String get catalogCordisHostClient => '后台和界面';

  @override
  String get catalogCordisHostOnly => '仅后台';

  @override
  String get catalogCordisClientOnly => '仅界面';

  @override
  String get catalogCordisPluginGone => '插件已不存在';

  @override
  String get catalogCordisStopFailed => '无法停止插件';

  @override
  String get catalogCordisRemoveOne => '将停止并删除此插件。';

  @override
  String get catalogCordisRemove => '移除';

  @override
  String get catalogCordisRemoved => '已移除';

  @override
  String get catalogCordisRemoveFailed => '移除失败';

  @override
  String get catalogCordisChat => '所属对话';

  @override
  String get catalogCordisMakeup => '组成';

  @override
  String get catalogCordisStopping => '正在停止…';

  @override
  String get catalogCordisRemoving => '正在移除…';

  @override
  String get catalogSeatGone => '插件已不可用';

  @override
  String catalogCordisRemoveTitle(String name) {
    return '移除「$name」？';
  }

  @override
  String catalogCordisRemoveVersions(int versions) {
    return '将停止此插件并删除全部 $versions 个版本。';
  }

  @override
  String catalogCordisVersionCount(int count) {
    return '$count 个';
  }

  @override
  String get catalogToolsSection => '工具';

  @override
  String get catalogAllSettings => '全部设置';

  @override
  String get chatBackgroundTaskNotice => '后台任务通知';

  @override
  String get chatBackgroundTaskMessage => '后台任务消息';

  @override
  String chatHeaderJobs(int count) {
    return '$count 个后台任务';
  }

  @override
  String get chatDeclineQuestion => '不回答';

  @override
  String get chatChats => '对话列表';

  @override
  String get chatViewChatDetails => '查看对话详情';

  @override
  String get chatUnsent => '未发送';

  @override
  String get chatFailedSubmission => '未送达，已保留';

  @override
  String get chatEditFailedSubmission => '编辑后重发';

  @override
  String get chatErrReasoningEffortUnsupported => '当前模型不支持此推理档位，请调整档位或换模型';

  @override
  String get chatSteerNextStep => '插话，下一步生效';

  @override
  String get chatQueuedAfterTurn => '排队中，本轮结束后发送';

  @override
  String get chatSteering => '插话中';

  @override
  String get chatQueued => '排队中';

  @override
  String get chatStoppingTurn => '正在停止本轮';

  @override
  String get chatSending => '发送中';

  @override
  String get chatSendNow => '立即发送';

  @override
  String get chatSwitchToSteer => '改为插话';

  @override
  String get chatWithdraw => '撤回';

  @override
  String get chatContinuedInNewChat => '已在新对话中继续';

  @override
  String get chatReadOriginalImageFailed => '没能打开原图，请重试。';

  @override
  String get chatRegenerateFailed => '没能重新生成这条回复，请重试。';

  @override
  String get chatRegeneratedInNewChat => '正在重新回答';

  @override
  String get chatRegenerateQueueUnknown => '无法确认排队消息是否已带到新对话。问题已放回输入框，检查后再发送，以免重复。';

  @override
  String get chatOpenedInNewChatReattach => '发送后保留为新版本，附件需重新添加';

  @override
  String get chatOpenedInNewChat => '正在编辑，发送后保留为新版本';

  @override
  String chatForkQueuedLeft(String message, int left) {
    return '$message（$left 条排队消息未能带走）';
  }

  @override
  String get chatReturnToOriginal => '返回原对话';

  @override
  String chatWaitingCount(int count) {
    return '$count 项待确认';
  }

  @override
  String chatWaitingBackToBottom(int count) {
    return '$count 项待确认，回到底部';
  }

  @override
  String get chatBackToBottom => '回到底部';

  @override
  String get chatCreateFailed => '没能新建对话，请重试。';

  @override
  String chatPresetFallback(String missing, String used) {
    return '预设「$missing」没有加载，这次新对话先用「$used」';
  }

  @override
  String chatPresetFallbackNoDefault(String used) {
    return '没有设默认预设，这次新对话先用「$used」';
  }

  @override
  String get chatSendMode => '发送方式';

  @override
  String get chatSteer => '插话';

  @override
  String get chatSteerHint => '不打断，AI 下一步会看到';

  @override
  String get chatInterruptAndSend => '中断并发送';

  @override
  String get chatInterruptHint => '停下当前任务，先处理这条';

  @override
  String get chatQueue => '排队';

  @override
  String get chatQueueHint => '本轮结束后发送';

  @override
  String get chatWithdrawnEditable => '已撤回，可修改后再发';

  @override
  String get chatWithdrawn => '已撤回';

  @override
  String chatAttachmentLimit(int count) {
    return '每条消息最多 $count 个附件';
  }

  @override
  String get chatAttachmentPermission => '缺少权限，去系统设置里开启';

  @override
  String get chatOpenAttachmentFailed => '没能打开附件';

  @override
  String get chatReadFailed => '没能读取内容';

  @override
  String get chatReadImageFailed => '没能读取图片';

  @override
  String get chatOpenChatFirst => '先打开一个对话';

  @override
  String get chatTurnCompleted => '这一轮已完成';

  @override
  String get chatTurnError => '这一轮出错了';

  @override
  String get chatAnswerHint => '输入回答…';

  @override
  String get chatAnswerMode => '发送文字将回答待答问题';

  @override
  String get chatMessageMode => '发送新消息';

  @override
  String get chatQuestionAnswered => '已回答';

  @override
  String get chatStarting => '正在启动';

  @override
  String get chatConnecting => '正在连接';

  @override
  String get chatDisconnected => '连接已断开';

  @override
  String get chatReconnecting => '重新连接中';

  @override
  String get chatGenerating => '生成中';

  @override
  String get chatGoToSettings => '去设置';

  @override
  String get chatConnectToSend => '连接引擎后即可发送';

  @override
  String get chatGeneratingSteerHint => '生成中，可直接插话';

  @override
  String get chatComposerHint => '给 DSH 发消息…';

  @override
  String get chatStopGenerating => '停止生成';

  @override
  String get chatGoal => '目标';

  @override
  String get chatGoalActions => '目标操作';

  @override
  String get chatGoalBlocked => '受阻';

  @override
  String chatGoalRoundLimit(int rounds, int max) {
    return '第 $rounds / $max 轮';
  }

  @override
  String chatGoalRound(int rounds) {
    return '第 $rounds 轮';
  }

  @override
  String get chatEditGoal => '编辑目标';

  @override
  String get chatPauseGoal => '暂停';

  @override
  String get chatPauseGoalHint => '先不自动推进';

  @override
  String get chatResumeGoal => '恢复';

  @override
  String get chatResumeGoalHint => '继续自动推进';

  @override
  String get chatClearGoal => '清除目标';

  @override
  String get chatGoalHint => '想完成什么目标？';

  @override
  String get chatClearGoalTitle => '清除目标？';

  @override
  String chatTodoCurrent(String content) {
    return '正在：$content';
  }

  @override
  String chatTodoNext(String content) {
    return '下一步：$content';
  }

  @override
  String get chatTodoAllDone => '全部完成';

  @override
  String chatTodoSemantics(String count, String label) {
    return '待办 $count，$label';
  }

  @override
  String get chatCollapseTodos => '收起清单';

  @override
  String get chatExpandTodos => '展开清单';

  @override
  String chatDockFolded(int count) {
    return '$count 条状态已叠起';
  }

  @override
  String get chatDockSpread => '展开';

  @override
  String get chatDockFold => '收起状态条';

  @override
  String get chatDockNext => '下一张';

  @override
  String get chatDockPrevious => '上一张';

  @override
  String get chatTodoNotStarted => '未开始';

  @override
  String get chatFile => '文件';

  @override
  String get chatFolder => '文件夹';

  @override
  String get chatChat => '对话';

  @override
  String get chatSubagent => '子代理';

  @override
  String get chatRecent => '最近';

  @override
  String get chatMentionSearching => '正在查找…';

  @override
  String get chatMentionNoFiles => '没找到匹配的文件，试试别的文件名。';

  @override
  String get chatMentionNoMatches => '没找到匹配的文件或对话，试试另一个关键词。';

  @override
  String get chatQuote => '引用';

  @override
  String get chatOpenFolder => '打开文件夹';

  @override
  String get chatJustNow => '刚刚';

  @override
  String chatMentionAgeMinutes(int count) {
    return '$count分钟';
  }

  @override
  String chatMentionAgeHours(int count) {
    return '$count小时';
  }

  @override
  String chatMentionAgeDays(int count) {
    return '$count天';
  }

  @override
  String chatMentionAgeMonths(int count) {
    return '$count个月';
  }

  @override
  String chatMentionAgeYears(int count) {
    return '$count年';
  }

  @override
  String get chatMermaidChart => 'Mermaid 图表';

  @override
  String get chatPreview => '预览';

  @override
  String get chatUnwrapLines => '不换行';

  @override
  String get chatWrapLines => '自动换行';

  @override
  String get chatAlertNote => '注意';

  @override
  String get chatAlertTip => '提示';

  @override
  String get chatAlertImportant => '重要';

  @override
  String get chatAlertWarning => '警告';

  @override
  String get chatAlertCaution => '小心';

  @override
  String get chatImage => '图片';

  @override
  String get chatImageNotFound => '找不到图片';

  @override
  String get chatImageOffline => '未连接 DSH';

  @override
  String get chatImageTooLarge => '图片过大';

  @override
  String get chatImageReadFailed => '没能读取图片文件，请重新选择。';

  @override
  String get chatImageDisplayFailed => '这张图片无法显示';

  @override
  String get chatImageTapToView => '轻点查看';

  @override
  String get chatImageTapToRetry => '轻点重试';

  @override
  String get chatImageUnsupportedAddress => '不支持的地址';

  @override
  String get chatMermaidNeedsNetwork => '需要联网';

  @override
  String get chatMermaidSyntaxError => '图表语法有误';

  @override
  String get chatChartPreview => '图表预览';

  @override
  String get chatCopyCode => '复制代码';

  @override
  String get chatChartClosed => '图表已关闭';

  @override
  String get chatViewTurnTrace => '查看本轮轨迹';

  @override
  String chatTokensPerSecond(int count) {
    return '约 $count tokens/秒';
  }

  @override
  String get chatNoTokensStreaming => '暂时没有收到新内容';

  @override
  String chatCurrentStep(String step) {
    return '这一步 $step';
  }

  @override
  String chatTodoProgress(int done, int total) {
    return '待办进度 $done/$total';
  }

  @override
  String chatProgress(int done, int total) {
    return '进度 $done/$total';
  }

  @override
  String get chatApproveCommand => '允许运行这条命令？';

  @override
  String get chatApproveWrite => '允许写入这个文件？';

  @override
  String get chatApproveEdit => '允许修改这个文件？';

  @override
  String get chatApproveWebpage => '允许打开这个网页？';

  @override
  String get chatApproveSearch => '允许联网搜索？';

  @override
  String chatApproveTool(String name) {
    return '允许使用「$name」？';
  }

  @override
  String get chatDecline => '拒绝';

  @override
  String get chatAllowOnce => '允许本次';

  @override
  String get chatAllowForChat => '本对话都允许';

  @override
  String get chatSaveToDownloads => '存到「下载」';

  @override
  String get chatCopyPath => '复制路径';

  @override
  String get chatOpenInDefaultApp => '用默认应用打开';

  @override
  String get chatDownloadsFolderHint => '下载/DSH-Go 文件夹';

  @override
  String chatSavedToDownloadsPath(String path) {
    return '已存到 下载/$path';
  }

  @override
  String chatSavedToPath(String path) {
    return '已存到 $path';
  }

  @override
  String chatDeliveredFiles(int count) {
    return '交付了 $count 个文件';
  }

  @override
  String chatGeneratedFiles(int count) {
    return '生成了 $count 个文件';
  }

  @override
  String chatAllFiles(int count) {
    return '全部 $count 个文件';
  }

  @override
  String get chatCollapseFileList => '收起文件列表';

  @override
  String chatExpandAllFiles(int count) {
    return '展开全部 $count 个文件';
  }

  @override
  String get chatDownloading => '正在下载…';

  @override
  String chatDownloadingPercent(int percent) {
    return '正在下载… $percent%';
  }

  @override
  String get chatOpening => '正在打开…';

  @override
  String get chatSavingToDownloads => '正在存到「下载」…';

  @override
  String get chatOpenInPhoneApp => '用手机上的应用打开';

  @override
  String get chatMoreActions => '更多操作';

  @override
  String get chatAlreadyInDownloads => '已在手机的「下载」里';

  @override
  String get chatArtifactCopyPathOnly => '当前连接不能读取文件内容，只能复制文件路径。';

  @override
  String get chatReplying => '正在回复';

  @override
  String get chatInterrupted => '已中断';

  @override
  String get chatGallery => '相册';

  @override
  String get chatTakePhoto => '拍照';

  @override
  String get chatAddAttachment => '添加图片或文件';

  @override
  String chatRemoveAttachment(String name) {
    return '移除「$name」';
  }

  @override
  String get chatAutoApproveCommands => '自动允许命令';

  @override
  String get chatAutoApproving => '自动允许中';

  @override
  String chatViewMoreChanges(int count) {
    return '查看改动，还有 $count 个文件';
  }

  @override
  String get chatViewChanges => '查看改动';

  @override
  String chatChangedFiles(int count) {
    return '改动了 $count 个文件';
  }

  @override
  String chatMoreFiles(int count) {
    return '还有 $count 个文件';
  }

  @override
  String chatFileChangeSemantics(String path, int added, int removed) {
    return '$path，新增 $added 行，删除 $removed 行';
  }

  @override
  String get chatNewFileSuffix => '  新建';

  @override
  String get chatPathCopied => '已复制路径';

  @override
  String chatCommandCompacted(int count, String tokens) {
    return '已压缩 $count 条历史记录（约 $tokens tokens）';
  }

  @override
  String chatCommandPermissionChanged(String name) {
    return '已切换为$name';
  }

  @override
  String chatCommandCurrentPermission(String name) {
    return '当前权限：$name';
  }

  @override
  String get chatCommandUnknownPermission => '没找到这个权限预设，请确认名称。';

  @override
  String get chatCommandFeedbackRequired => '写上反馈内容再发送';

  @override
  String get chatCommandFeedbackSubmitted => '反馈已提交';

  @override
  String get chatCommandNothingToCompact => '对话里还没有需要压缩的内容。';

  @override
  String get chatCommandCompactionCancelled => '已取消压缩';

  @override
  String get chatCommandCompactionBusy => '正在忙，稍后再压缩';

  @override
  String get chatCommandCompactedSaveFailed => '已压缩，但没能保存';

  @override
  String get chatCommandCompactUsage => '/compact 不带参数';

  @override
  String get chatCommandHistoryChanged => '对话内容刚有变化，请再试一次。';

  @override
  String get chatCommandCompactionFailed => '没能完成压缩，请再试一次';

  @override
  String get chatCommandCompactionIncomplete => '这次压缩没完成，回到对话查看进度。';

  @override
  String get chatCommandPlanEnabled => '已进入计划模式';

  @override
  String get chatCommandPlanEnabling => '下一步起进入计划模式';

  @override
  String get chatCommandPlanDisabled => '已退出计划模式';

  @override
  String get chatCommandPlanDisabling => '下一步起退出计划模式';

  @override
  String get chatCommandPlanCancelled => '已取消进入计划模式';

  @override
  String get chatCommandPlanInactive => '当前未开启计划模式';

  @override
  String get chatCommandPlanNoAttachments => '退出计划模式时不能附带文件';

  @override
  String get chatCommandNoGoal => '这段对话还没设置目标。';

  @override
  String get chatCommandGoalRequired => '写上新的目标再发送';

  @override
  String get chatCommandGoalAttachments => '附件需要和目标一起发送';

  @override
  String get chatCommandGoalCleared => '已清除目标';

  @override
  String get chatCommandGoalInvalid => '当前目标无法执行，请打开目标检查。';

  @override
  String get chatCommandGoalExists => '这段对话已有目标。可以编辑它，或先清除再新建。';

  @override
  String get chatCommandGoalCreated => '已设置目标';

  @override
  String get chatCommandGoalUpdated => '已更新目标';

  @override
  String get chatCommandGoalPaused => '已暂停目标';

  @override
  String get chatCommandGoalResumed => '已继续目标';

  @override
  String get chatCommandCurrentGoal => '当前目标';

  @override
  String get chatCommandGoalBlocked => '等待处理';

  @override
  String chatCommandGoalSummary(String title, String objective, String status, int rounds, int max) {
    return '$title\n$objective\n$status，第 $rounds/$max 轮';
  }

  @override
  String get chatCommandFailed => '执行失败';

  @override
  String get chatImageStorageDenied => '图片还没保存。请在系统设置里允许文件访问，再试一次。';

  @override
  String get chatImageCannotSave => '这张图片不支持保存。';

  @override
  String get chatImageDownloadFailed => '图片下载失败，请重试';

  @override
  String get chatImageSaveFailed => '没能保存图片，请检查存储空间后重试。';

  @override
  String get chatImageSavedToPhotos => '已保存到相册';

  @override
  String get chatShareFailed => '没能打开分享菜单，请重试。';

  @override
  String get chatSubmit => '提交';

  @override
  String get chatSelectText => '选择文字';

  @override
  String get chatRegenerate => '重新回答';

  @override
  String get chatPreviousReplyVersion => '上一版回答';

  @override
  String get chatNextReplyVersion => '下一版回答';

  @override
  String get chatBranchFromHere => '从这里分叉';

  @override
  String get chatEditAndResend => '编辑后重发';

  @override
  String get chatRegenerateHint => '保留原回答，在同一对话里切换版本';

  @override
  String get chatBranchHint => '在新对话中继续，原对话不变';

  @override
  String get chatEditResendHint => '在输入框修改，重发后可切换版本；附件需重新添加';

  @override
  String get chatSaveToPhotos => '保存到相册';

  @override
  String get chatCopyAll => '全部复制';

  @override
  String get chatRequestRetrying => '请求失败，正在重试';

  @override
  String chatRequestRetryAttempt(int count) {
    return '请求失败，正在重试（第 $count 次）';
  }

  @override
  String chatRequestRetryLimit(int count, int max) {
    return '请求失败，正在重试（$count/$max）';
  }

  @override
  String chatSubscriptionExpired(String name) {
    return '$name 登录已失效';
  }

  @override
  String get chatProviderKeyMissing => '该渠道还没填 API Key';

  @override
  String get chatDeepSeekKeyMissing => '未设置 DeepSeek API Key，请在账号设置里添加。';

  @override
  String get chatOutputLimitReached => '已达单次输出上限';

  @override
  String get chatTurnBlocked => '本轮已被拦截';

  @override
  String get chatTurnEngineRestarted => '引擎重启过，本轮已中断';

  @override
  String get chatSignInAgain => '重新登录';

  @override
  String chatQuestionsTitle(int count) {
    return '有 $count 个问题想问你';
  }

  @override
  String get chatOneQuestion => '有个问题想问你';

  @override
  String get chatMultipleChoices => '可多选';

  @override
  String get chatCustomAnswer => '其他回答';

  @override
  String get chatCustomAnswerHint => '输入你的回答';

  @override
  String chatQuoteSemantics(String text) {
    return '引用：$text';
  }

  @override
  String get chatRemoveQuote => '移除引用';

  @override
  String get chatReadOnlySubagent => '一次性子代理，只能查看';

  @override
  String get chatThinkingActive => '思考中';

  @override
  String get chatThinking => '思考';

  @override
  String get chatTranslate => '翻译';

  @override
  String get chatTranslationUnavailable => '翻译暂不可用';

  @override
  String get chatViewOriginal => '查看原文';

  @override
  String get chatViewTranslation => '查看译文';

  @override
  String get chatTranslating => '正在翻译';

  @override
  String chatToolFailures(String label, int count) {
    return '$label，$count 个失败';
  }

  @override
  String get chatToolNeedsApproval => '需要授权后才能执行';

  @override
  String get chatCommand => '命令';

  @override
  String chatToolLineRange(int first, int last) {
    return '，第 $first⁠–⁠$last 行';
  }

  @override
  String get chatParameters => '参数';

  @override
  String get chatOutput => '输出';

  @override
  String get chatResult => '结果';

  @override
  String get chatError => '错误';

  @override
  String get chatChanges => '改动';

  @override
  String get chatContent => '内容';

  @override
  String get chatNoOutput => '这次运行没有返回内容';

  @override
  String get chatSearchIncomplete => '部分目录读不了，结果可能不全';

  @override
  String get chatToolDeclined => '已拒绝这次调用';

  @override
  String get chatToolRunning => '正在执行…';

  @override
  String get chatNoDetails => '没有可显示的详情';

  @override
  String chatOutputHiddenLines(int count, String shown) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '中间省略 $shown 行');
    return '$_temp0';
  }

  @override
  String chatOutputHiddenChars(String count) {
    return '中间省略 $count 字';
  }

  @override
  String chatOutputSummary(int count, String lines, String chars) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '共 $lines 行');
    return '$_temp0，$chars 字';
  }

  @override
  String get chatOutputViewAll => '查看全部';

  @override
  String get chatOutputCopyAll => '复制全文';

  @override
  String get chatOutputCopied => '已复制全文';

  @override
  String get chatOutputToEnd => '跳到末尾';

  @override
  String get chatOutputToStart => '回到开头';

  @override
  String get chatErrApiKey => 'API Key 无效或已过期';

  @override
  String get chatErrForbidden => '凭据不可用或权限不足';

  @override
  String get chatErrBalance => '余额不足';

  @override
  String get chatErrAccountQuota => '账号额度已用完';

  @override
  String get chatErrRateLimit => '请求太频繁，请稍等再试。';

  @override
  String get chatErrContextLength => '对话太长。若 /compact 也失败，请新建对话或换模型';

  @override
  String get chatErrModelUnavailable => '模型服务暂时不可用';

  @override
  String get chatErrModelTimeout => '模型响应超时';

  @override
  String get chatErrModelConnection => '没能连上模型服务';

  @override
  String get chatErrModelEmpty => '模型没有返回内容，可以重试或换一个模型。';

  @override
  String get chatErrEngineOutdated => '这个模型需要新版引擎';

  @override
  String get chatErrModelUnsupported => '当前模型不可用';

  @override
  String get chatSwitchModel => '换模型';

  @override
  String get chatErrTurn => '本轮出错了';

  @override
  String chatTurnSteps(int count) {
    return '$count 步';
  }

  @override
  String chatTurnFootnoteSemantics(String summary) {
    return '本轮 $summary，查看本轮轨迹';
  }

  @override
  String chatTurnToolCalls(int count) {
    return '$count 次工具调用';
  }

  @override
  String chatTurnMessages(int count) {
    return '$count 条消息';
  }

  @override
  String chatTurnThoughts(int count) {
    return '$count 段思考';
  }

  @override
  String chatGoalSemantics(String objective) {
    return '目标，$objective';
  }

  @override
  String chatGoalStateSemantics(String objective, String state) {
    return '目标，$objective，$state';
  }

  @override
  String chatTodoItemSemantics(String content, String state) {
    return '$content，$state';
  }

  @override
  String chatMentionSemantics(String kind, String label) {
    return '$kind：$label';
  }

  @override
  String chatArtifactSemantics(String name, String description) {
    return '$name，$description';
  }

  @override
  String get chatTimeline => '时间线';

  @override
  String chatTimelineSemantics(String title, String percent) {
    return '时间线：$title，完成 $percent';
  }

  @override
  String get chatTimelineTasks => '任务';

  @override
  String get chatTimelineEmpty => '这段对话还没有任务记录';

  @override
  String chatTimelineBlockedBy(String reason) {
    return '受阻：$reason';
  }

  @override
  String get chatTimelineUncertain => '尚未确认';

  @override
  String get chatTimelineForYou => '需要你做的';

  @override
  String get chatTimelineDone => '已完成';

  @override
  String get chatTimelineActive => '进行中';

  @override
  String get chatTimelinePending => '待开始';

  @override
  String get chatTimelineBlocked => '受阻';

  @override
  String chatTimelineReportMinutes(int minutes) {
    return '$minutes 分钟';
  }

  @override
  String chatTimelineReportHours(int hours) {
    return '$hours 小时';
  }

  @override
  String get chatTimelineNow => '正在做';

  @override
  String chatTimelineUpdated(String when) {
    return '$when更新';
  }

  @override
  String chatTimelineShare(String percent) {
    return '占上一级 $percent';
  }

  @override
  String chatTimelineTaskCount(int count) {
    return '$count 项任务';
  }

  @override
  String get chatTimelineAsk => '待你处理';

  @override
  String get chatTimelinePaused => '已暂停';

  @override
  String get chatTimelinePause => '暂停';

  @override
  String get chatTimelineResume => '继续';

  @override
  String get chatTimelinePausePlan => '暂停整个计划';

  @override
  String get chatTimelineResumePlan => '继续整个计划';

  @override
  String get chatTimelinePauseHint => 'DSH 会在安全的节点停下，已做的进度都保留';

  @override
  String get chatTimelineResumeHint => 'DSH 会从停下的地方接着做';

  @override
  String get chatTimelineDiscuss => '留言';

  @override
  String get chatTimelineDiscussHint => '留言存进时间线，DSH 会在安全的节点看并回复';

  @override
  String get chatTimelinePriority => '优先级';

  @override
  String get chatTimelinePriorityNone => '无';

  @override
  String get chatTimelineActions => '更多操作';

  @override
  String chatTimelineAbout(String title) {
    return '关于「$title」';
  }

  @override
  String get chatTimelineNoteHint => '想让 DSH 知道什么…';

  @override
  String get chatTimelineNoteSend => '发送';

  @override
  String get chatTimelineYou => '你';

  @override
  String get chatTimelineAsked => '已告诉 DSH，它会在安全的节点处理';

  @override
  String get chatTimelineNoted => '留言已发给 DSH';

  @override
  String get chatTimelineSavedOnly => '已存进时间线，但没能告诉 DSH，稍后可以再说一次';

  @override
  String get chatTimelineUnavailable => '这台主机不能在手机上改时间线';

  @override
  String get chatTimelineEditFailed => '没能更新任务，请重试。';

  @override
  String get chatTimelineReceiptWaiting => '等 DSH 处理';

  @override
  String get chatTimelineReceiptSending => '发送中';

  @override
  String get chatTimelineReceiptUnknown => '可能没送达';

  @override
  String get chatTimelineOutcomeApplied => '已处理';

  @override
  String get chatTimelineOutcomeCompleted => '已完成';

  @override
  String get chatTimelineOutcomeAnswered => '已回复';

  @override
  String get chatTimelineOutcomeUnavailable => '没法处理';

  @override
  String get chatTimelineOutcomeSuperseded => '已被新请求替代';

  @override
  String get chatTimelineMsgControls => '工作控制';

  @override
  String get chatTimelineMsgNotes => '讨论';

  @override
  String get chatTimelineMsgTask => '任务';

  @override
  String get chatTimelineMsgPlan => '计划';

  @override
  String get chatTimelineMsgLatest => '最近进展';

  @override
  String get chatTimelineMsgDetails => '详情';

  @override
  String get chatTimelineMsgReference => '回复引用';

  @override
  String get chatTimelineMsgPause => '请在安全节点暂停此范围内进行中或待开始的任务，并记录原因。保留已保存的进度和现有阻塞状态。如果还有用户要求的其他工作，请继续处理，否则结束本轮。';

  @override
  String get chatTimelineMsgResume => '继续所选范围内的任务，保留进度。先检查阻塞依赖，再将可执行叶任务设为进行中。';

  @override
  String get chatTimelineMsgControlReply => '记录任务状态的变化，再使用回复引用通过 timeline_reply 说明结果或阻碍。';

  @override
  String get chatTimelineMsgNoteRequest => '请在安全节点处理用户留言，使用回复引用通过 timeline_reply 保存结果，然后继续当前工作。';

  @override
  String get chatTimelineMsgUserNote => '用户留言';

  @override
  String get chatTimelineChronicle => '时间脉络';

  @override
  String get chatTimelineChronicleAll => '全部';

  @override
  String get chatTimelineChronicleReports => '周期报告';

  @override
  String get chatTimelineChronicleMilestones => '任务演进';

  @override
  String get chatTimelineChronicleDiscussions => '讨论';

  @override
  String get chatTimelineChronicleEmpty => '还没有任务进展记录';

  @override
  String chatTimelineCalls(int count) {
    return '$count 次调用';
  }

  @override
  String chatTimelineMoved(int count) {
    return '推进 $count 项任务';
  }

  @override
  String chatTimelineHiatus(String span) {
    return '休止 $span';
  }

  @override
  String chatTimelineShowMore(int count) {
    return '展开其余 $count 项';
  }

  @override
  String get chatTimelineShowLess => '收起';

  @override
  String get chatTimelineReadMore => '展开全文';

  @override
  String get chatTimelineChildReports => '下级汇总';

  @override
  String chatTimelineInspectRollup(String levels) {
    return '查看下级汇总（$levels）';
  }

  @override
  String get chatTimelineAwaitingReply => '等 DSH 回复';

  @override
  String get chatTimelineOpenDetails => '详情';

  @override
  String get chatTimelineHistory => '演进记录';

  @override
  String get chatTimelineRelatedReports => '相关报告';

  @override
  String get chatTimelineSubtasks => '子任务';

  @override
  String get chatTimelineDescription => '说明';

  @override
  String get chatTimelineDetailsText => '详细记录';

  @override
  String get chatTimelineLatestNote => '最新备注';

  @override
  String get chatTimelineUnits => '完成量';

  @override
  String get chatTimelineWeight => '权重';

  @override
  String get chatTimelineSerial => '依次进行';

  @override
  String get chatTimelineParallel => '同时进行';

  @override
  String get chatTimelineCreated => '创建于';

  @override
  String get chatTimelineLastUpdate => '更新于';

  @override
  String get chatTimelineCoverage => '覆盖时段';

  @override
  String get chatTimelineWorked => '工作时长';

  @override
  String chatTimelineWorkedFor(String span) {
    return '工作 $span';
  }

  @override
  String get chatTimelineToolCalls => '工具调用';

  @override
  String get chatTimelineCadence => '周期';

  @override
  String get chatTimelineProgressLines => '进展';

  @override
  String get chatTimelineWindowTasks => '这段时间推进的任务';

  @override
  String chatTimelineAllNotes(int count) {
    return '全部 $count 条讨论';
  }

  @override
  String chatTimelineReportError(String error) {
    return '最近一份报告没写成：$error';
  }

  @override
  String get chatTimelineGone => '这一项已不在时间线里';

  @override
  String chatTimelineRenamed(String title) {
    return '当时叫「$title」';
  }

  @override
  String get chatTimelineMsgReport => '报告';

  @override
  String get chatTimelineMsgProgress => '进度';

  @override
  String get chatTimelineMsgUncertain => '待定事项';

  @override
  String get chatTimelineMsgUserActions => '你可以做的事';

  @override
  String chatTimelineSpanDays(int days, int hours) {
    return '$days 天 $hours 小时';
  }

  @override
  String chatTimelineSpanDaysOnly(int days) {
    return '$days 天';
  }

  @override
  String get chatRetrying => '正在重试…';

  @override
  String get chatContinuing => '正在继续…';

  @override
  String get chatHtmlPage => '网页';

  @override
  String chatHtmlFixMessage(String title, String errors) {
    return '网页「$title」运行出错：\n$errors\n请修复后重新给出完整的 HTML。';
  }

  @override
  String get commonCancel => '取消';

  @override
  String get commonRetry => '重试';

  @override
  String get commonClose => '关闭';

  @override
  String get commonCopied => '已复制';

  @override
  String get commonSave => '保存';

  @override
  String get commonSettings => '设置';

  @override
  String get commonBack => '返回';

  @override
  String get commonCopy => '复制';

  @override
  String get commonDone => '完成';

  @override
  String get commonDelete => '删除';

  @override
  String get commonInstall => '安装';

  @override
  String get commonShare => '分享';

  @override
  String get commonAdd => '添加';

  @override
  String get commonEdit => '编辑';

  @override
  String get commonClear => '清除';

  @override
  String get commonCollapse => '收起';

  @override
  String get commonEnable => '启用';

  @override
  String get commonOpen => '打开';

  @override
  String get commonDetails => '详情';

  @override
  String get commonMore => '更多';

  @override
  String get commonCreate => '创建';

  @override
  String get commonSend => '发送';

  @override
  String get commonStop => '停止';

  @override
  String get commonPaste => '粘贴';

  @override
  String get commonHide => '隐藏';

  @override
  String get commonLater => '稍后';

  @override
  String get commonConfirm => '确认';

  @override
  String get commonRename => '重命名';

  @override
  String get commonContinue => '继续';

  @override
  String get commonNotSet => '未设置';

  @override
  String get commonDefault => '默认';

  @override
  String get commonSaved => '已保存';

  @override
  String get commonSaveFailed => '保存失败';

  @override
  String get commonSaveFailedRetry => '保存失败，请重试';

  @override
  String get commonFailedTryAgain => '操作失败，请重试';

  @override
  String get commonEngineUnreachable => '无法连接引擎';

  @override
  String get commonStorageFull => '存储空间不足';

  @override
  String get commonConnectionFailed => '连接失败';

  @override
  String get commonCopyLink => '复制链接';

  @override
  String get commonOpenWith => '用其他应用打开';

  @override
  String get commonOpenInWeb => '在网页版打开';

  @override
  String get commonUntitledChat => '未命名对话';

  @override
  String get commonNewChat => '新对话';

  @override
  String get commonYesterday => '昨天';

  @override
  String get commonSignedIn => '已登录';

  @override
  String get commonSignIn => '登录';

  @override
  String get commonSignOut => '退出登录';

  @override
  String get commonThisPhone => '本机';

  @override
  String get commonRemoteHost => '远程主机';

  @override
  String get commonWeb => '网页版';

  @override
  String get commonFollowSystem => '跟随系统';

  @override
  String get commonLight => '浅色';

  @override
  String get commonDark => '深色';

  @override
  String get commonInProgress => '进行中';

  @override
  String get commonCompleted => '已完成';

  @override
  String get commonStopped => '已停止';

  @override
  String get commonCancelled => '已取消';

  @override
  String get commonRunning => '运行中';

  @override
  String get commonPaused => '已暂停';

  @override
  String get commonDeclined => '已拒绝';

  @override
  String get commonFailed => '失败';

  @override
  String get commonStopping => '正在停止';

  @override
  String get commonWaitingApproval => '等待确认';

  @override
  String get commonWaitingAnswer => '等待回答';

  @override
  String get commonNotConnected => '未连接';

  @override
  String get commonInstalled => '已安装';

  @override
  String get commonName => '名称';

  @override
  String get commonStatus => '状态';

  @override
  String get commonVersion => '版本';

  @override
  String get commonOther => '其他';

  @override
  String get commonPin => '置顶';

  @override
  String get commonReply => '回复';

  @override
  String get commonUpdate => '更新';

  @override
  String get commonViewLogs => '查看日志';

  @override
  String commonItemCount(int count) {
    return '$count 项';
  }

  @override
  String commonMonthDay(String month, int day) {
    return '$month月$day日';
  }

  @override
  String get engineNewChatDefaultsLast => '新对话默认（上次选择）';

  @override
  String get engineNewChatDefaultsFixed => '新对话默认（固定）';

  @override
  String get engineNewChatUseLast => '沿用上次';

  @override
  String get engineNewChatUseFixed => '固定默认';

  @override
  String get engineNewChatDefaultsHint => '保存在当前主机，仅影响新对话的模型与思考深度。\n\n权限维持独立默认，不继承临时会话授权。';

  @override
  String get engineNewChatDefaultsLegacy => '当前引擎只能沿用上次选择，不能设置固定默认，也无法确认切换时是否保存成功。';

  @override
  String get engineNewChatDefaultsUnsupported => '此主机没有可编辑的默认模型设置';

  @override
  String get engineNewChatDefaultsSelectionUnavailable => '此模型或思考深度已不可用，请重新选择。';

  @override
  String get engineNewChatDefaultsInheritedEffort => '主机基础配置已固定思考深度，此处无法为无思考模型清除，请先修改主机配置。';

  @override
  String get engineNewChatDefaultsSaving => '正在保存并确认默认值…';

  @override
  String get engineNewChatDefaultsUnconfirmed => '无法确认新对话的默认设置。刷新后核对模型和思考深度。';

  @override
  String get engineModelDefaultSaveFailed => '当前对话已切换模型，但新对话默认未保存，请到「设置 › 模型」重试。';

  @override
  String get engineAccountSignedIn => '已登录 DeepSeek 账号';

  @override
  String get engineAccountSignOutTitle => '退出 DeepSeek 账号？';

  @override
  String get engineAccountSignOutBusy => '退出会立即中断正在使用账号模型的任务，对话和文件会保留。';

  @override
  String get engineAccountSignOutBody => '退出后账号模型不可用；对话、文件和 API Key 均会保留，随时可重登。';

  @override
  String get engineAccountSignOutUnknown => '无法确认是否有任务正在使用此账号。若有，退出登录会立即中断这些任务。';

  @override
  String get engineAccountSignOutFailed => '退出登录失败，请稍后重试。';

  @override
  String get engineAccountTitle => '账号';

  @override
  String get engineAccountRefresh => '刷新';

  @override
  String get engineAccountDeepSeek => 'DeepSeek 账号';

  @override
  String get engineAccountProfileUnavailable => '资料暂时读不到';

  @override
  String get engineAccountBalance => '余额';

  @override
  String get engineAccountBalanceHint => '账号模型的费用从余额中扣除';

  @override
  String get engineAccountBalanceEngineOff => '引擎未运行，启动后显示余额';

  @override
  String get engineAccountTopUp => '去充值';

  @override
  String get engineAccountUsageDetails => '用量明细';

  @override
  String get engineAccountToppedUpBalance => '充值余额';

  @override
  String get engineAccountGrantedBalance => '赠送余额';

  @override
  String get engineAccountBalanceUnavailable => '余额暂时读不到';

  @override
  String get engineAccountNoKeyNeeded => '登录后无需 API Key';

  @override
  String get engineAccountUnsupported => '当前引擎不支持账号登录';

  @override
  String get engineAccountSignInDeepSeek => '用 DeepSeek 账号登录';

  @override
  String get engineAccountAutoStart => '引擎未运行，登录时会自动启动';

  @override
  String get engineAccountReplaceKey => '更换 Key';

  @override
  String get engineAccountClearKeyTitle => '清除 API Key？';

  @override
  String get engineAccountClearKeyBody => '删除 App 内保存的 Key；若本机引擎正在运行，引擎里的 Key 也会一并清除。';

  @override
  String get engineAccountBrowserFailed => '无法打开浏览器。请确认设备已安装可用的浏览器。';

  @override
  String get engineAccountSignInSuccess => '登录成功';

  @override
  String get engineAccountAlmostReady => '马上就好';

  @override
  String get engineAccountStartingEngine => '正在启动引擎';

  @override
  String get engineAccountOpenSignInNext => '随后打开登录页';

  @override
  String get engineAccountPreparingSignIn => '正在准备登录';

  @override
  String get engineAccountOpenDeepSeekNext => '马上打开 DeepSeek 登录页';

  @override
  String get engineAccountFinishInBrowser => '在浏览器中完成登录';

  @override
  String get engineAccountReturnToDsh => '登录完成后回到 DSH Go';

  @override
  String get engineAccountFinishingSignIn => '正在完成登录';

  @override
  String get engineAccountSavingSignIn => '正在保存登录信息';

  @override
  String get engineAccountAwaitingResult => '等待浏览器返回登录结果。';

  @override
  String get engineAccountCopySignInLink => '复制登录链接';

  @override
  String get engineAccountReopenSignIn => '重新打开登录页';

  @override
  String get engineAccountCancelSignIn => '取消登录';

  @override
  String get engineAccountSignInLinkCopied => '登录链接已复制';

  @override
  String get engineAccountSigningIn => '登录中';

  @override
  String get engineAccountSignedOut => '未登录';

  @override
  String get engineAccountUsageFact => '用量从账号余额中扣除';

  @override
  String get engineAccountBrowserFact => '在浏览器中登录，密码不经过 DSH';

  @override
  String get engineAccountCredentialsFact => '登录凭据只保存在本机';

  @override
  String get engineSubagentTitle => '子代理';

  @override
  String get engineAgentLoopTitle => 'Agent 循环';

  @override
  String get engineShellTitle => '命令执行';

  @override
  String get engineSearchTitle => '联网搜索';

  @override
  String get engineGeneralTitle => '通用设置';

  @override
  String get engineSettingsTitle => '引擎参数';

  @override
  String get engineSettingsReadFailed => '无法读取引擎设置。确认主机已连接后重试。';

  @override
  String get engineSettingsRun => '运行';

  @override
  String get engineSettingsPlugins => '插件';

  @override
  String get engineSettingsPluginInventory => '插件清单';

  @override
  String get engineSettingsPluginStopped => '插件没有在运行';

  @override
  String get engineSettingsEnablePlugin => '启用后再来设置';

  @override
  String get engineSettingsNoEditableFields => '这些设置无法在此编辑。';

  @override
  String get engineFieldRestoreDefault => '恢复默认';

  @override
  String get engineFieldDecrease => '减少';

  @override
  String get engineFieldIncrease => '增加';

  @override
  String get engineFieldRemove => '移除';

  @override
  String get engineFieldShow => '显示';

  @override
  String get engineFieldFromEnvironment => '由启动环境提供';

  @override
  String get engineFieldItem => '项';

  @override
  String get engineFieldAlreadyAdded => '已经添加过';

  @override
  String get engineFieldEnterName => '填写名称';

  @override
  String get engineFieldEnterNumber => '填写数值';

  @override
  String get engineFieldValue => '值';

  @override
  String get engineFieldNew => '新建';

  @override
  String get engineFieldRequired => '必填';

  @override
  String get engineGeneralMissing => '这台主机没有通用设置';

  @override
  String get engineSettingsVersionRequired => '需要 DSH 0.2.1 或更新版本';

  @override
  String get engineGeneralWebDisplay => '网页版显示';

  @override
  String get engineGeneralWebSending => '网页版发送';

  @override
  String get engineGeneralWebOnlyHint => '仅影响当前主机网页版，不影响原生聊天';

  @override
  String get engineSubagentModelsTitle => '子代理模型';

  @override
  String get engineChatLogTitle => '对话日志';

  @override
  String get engineThinkingTranslationTitle => '思考过程翻译';

  @override
  String get enginePluginIndexesTitle => '插件市场索引';

  @override
  String get enginePermissionTitle => '权限';

  @override
  String get engineAgentPresetsTitle => 'Agent 预设';

  @override
  String get engineDefaultModelTitle => '默认模型';

  @override
  String get engineWebAppearanceTitle => '网页版外观';

  @override
  String get engineLanguageTitle => '语言';

  @override
  String get engineFieldCommandTimeout => '命令超时';

  @override
  String get engineFieldMaxOutput => '输出上限';

  @override
  String get engineFieldMaxTimeout => '最长可申请超时';

  @override
  String get engineFieldMaxSpill => '转存文件上限';

  @override
  String get engineFieldGracePeriod => '终止宽限时间';

  @override
  String get engineFieldDefaultCwd => '默认工作目录';

  @override
  String get engineFieldFollowChat => '跟随对话';

  @override
  String get engineSubagentMaxDepth => '最大递归深度';

  @override
  String get engineFieldLayersUnit => '层';

  @override
  String get engineSubagentMaxActive => '同时运行上限';

  @override
  String get engineFieldCountUnit => '个';

  @override
  String get engineSubagentAllowModelChoice => '允许 AI 给子代理选模型';

  @override
  String get engineSubagentAllowedModels => '可选模型';

  @override
  String get engineAgentMaxParallelCalls => '每步并行工具调用上限';

  @override
  String get engineFieldSearchProvider => '搜索服务';

  @override
  String get engineFieldFetchProvider => '网页抓取服务';

  @override
  String get engineFieldBaseUrl => '服务地址';

  @override
  String get engineSearchMaxUses => '每次请求最多搜索';

  @override
  String get engineFieldTimesUnit => '次';

  @override
  String get engineSearchHelperModel => '辅助模型';

  @override
  String get engineFieldApiVersion => 'API 版本';

  @override
  String get engineFieldMaxTokens => '最大输出长度';

  @override
  String get engineSearchResultsPerSearch => '每次搜索结果数';

  @override
  String get engineFieldResultsUnit => '条';

  @override
  String get engineSearchSendOriginalQuestion => '搜索时附带用户原问题';

  @override
  String get engineTranslationProvider => '翻译服务';

  @override
  String get engineTranslationAccountPaid => 'DeepSeek 账号（付费）';

  @override
  String get engineTranslationApiPaid => 'DeepSeek API（付费）';

  @override
  String get engineTranslationTargetLanguage => '目标语言';

  @override
  String get engineTranslationFollowLanguage => '跟随界面语言';

  @override
  String get engineTranslationLanguageHint => '填 auto 或语言代码，如 zh、en、ja';

  @override
  String get enginePluginIndexSources => '索引源';

  @override
  String get enginePluginIndexUrl => '索引地址';

  @override
  String get engineFieldHttpUrlHint => '以 http:// 或 https:// 开头的地址';

  @override
  String get enginePermissionNewChat => '新对话默认权限';

  @override
  String get engineAgentDefaultPreset => '默认 Agent 预设';

  @override
  String get engineProviderTitle => '渠道';

  @override
  String get engineModelTitle => '模型';

  @override
  String get engineFieldReasoningEffort => '思考深度';

  @override
  String get engineGeneralShowCodingView => '显示代码工作视图';

  @override
  String get engineGeneralWorkDetails => '工作步骤展示';

  @override
  String get engineFieldCompact => '简洁';

  @override
  String get engineFieldStandard => '标准';

  @override
  String get engineFieldDetailed => '详细';

  @override
  String get engineFieldVerbose => '完全展开';

  @override
  String get engineGeneralCollapseTiming => '工作步骤收起时机';

  @override
  String get engineGeneralOnCompletion => '回答结束后';

  @override
  String get engineGeneralOnNewMessage => '有新消息时';

  @override
  String get engineGeneralPerformanceUsage => '性能与用量';

  @override
  String get engineGeneralLinkOpening => '链接打开方式';

  @override
  String get engineGeneralAppSidebar => '应用内侧栏';

  @override
  String get engineGeneralDefaultBrowser => '默认浏览器';

  @override
  String get engineGeneralBusySend => 'AI 工作时发送';

  @override
  String get engineGeneralQueueSend => '排队发送';

  @override
  String get engineGeneralSteerSend => '插话发送';

  @override
  String get engineFieldTheme => '主题';

  @override
  String get engineFieldFontSize => '字号';

  @override
  String get engineFieldCodeFontSize => '代码字号';

  @override
  String get engineFieldTerminalFontSize => '终端字号';

  @override
  String get engineFieldTextFont => '正文字体';

  @override
  String get engineFieldCodeFont => '代码字体';

  @override
  String get engineFieldTerminalFont => '终端字体';

  @override
  String get engineFieldInterfaceLanguage => '界面语言';

  @override
  String get engineFieldSecondsUnit => '秒';

  @override
  String get engineFieldBytesUnit => '字节';

  @override
  String get engineFieldGreaterThanZero => '大于 0';

  @override
  String get engineFieldEnterNumeric => '请填数字';

  @override
  String get engineFieldEnterInteger => '请填整数';

  @override
  String get engineFieldInvalidFormat => '格式不对';

  @override
  String get engineFieldAddress => '地址';

  @override
  String get engineFieldToken => '令牌';

  @override
  String get engineFieldService => '服务';

  @override
  String get engineFieldTimeout => '超时';

  @override
  String get engineFieldQuantity => '数量';

  @override
  String get engineFieldMaxUses => '最多次数';

  @override
  String get engineFieldMaxRetries => '最多重试次数';

  @override
  String get engineFieldConcurrency => '并发数';

  @override
  String get engineFieldInterval => '间隔';

  @override
  String get engineFieldPrompt => '提示词';

  @override
  String get engineFieldSystemPrompt => '系统提示词';

  @override
  String get engineFieldTemperature => '温度';

  @override
  String get engineFieldDebugMode => '调试模式';

  @override
  String get engineFieldVerboseLogs => '详细日志';

  @override
  String get engineFieldPath => '路径';

  @override
  String get engineFieldCwd => '工作目录';

  @override
  String get engineFieldCommand => '命令';

  @override
  String get engineFieldArguments => '参数';

  @override
  String get engineFieldEnvironment => '环境变量';

  @override
  String get engineFieldHeaders => '请求头';

  @override
  String get engineFieldProxy => '代理';

  @override
  String get engineFieldAuto => '自动';

  @override
  String get engineFieldEnabled => '开启';

  @override
  String get engineFieldOn => '开';

  @override
  String get engineFieldOff => '关';

  @override
  String get engineFieldLow => '低';

  @override
  String get engineFieldMedium => '中';

  @override
  String get engineFieldHigh => '高';

  @override
  String get engineFieldMax => '最高';

  @override
  String get engineFieldNone => '无';

  @override
  String get engineFieldModified => '已修改';

  @override
  String get engineFieldLocked => '由配置文件固定';

  @override
  String get engineFieldSharedWithModel => '与模型共用';

  @override
  String get engineFieldNotConfigured => '未配置';

  @override
  String get engineFieldConfigured => '已配置';

  @override
  String get engineSettingsMissing => '这台主机没有这项设置';

  @override
  String get engineSettingsPluginDisabled => '相关插件未启用';

  @override
  String get engineSettingsReadOnly => '引擎设置是只读的，这里只能查看';

  @override
  String get engineSubagentSavedUnavailable => '已保存但当前不可用';

  @override
  String get engineSubagentKeepOneModel => '至少保留一个模型';

  @override
  String get engineSubagentLimits => '运行限制';

  @override
  String get engineSubagentModelSelection => '模型选择';

  @override
  String get engineSubagentPickFirstModel => '选一个模型后生效';

  @override
  String get engineSubagentReadModelsFailed => '无法读取子代理可用的模型。确认主机已连接后重试。';

  @override
  String get engineSubagentNoModels => '没有可用模型。在「设置 › 模型」中添加模型后再试。';

  @override
  String get engineSubagentConnectModel => '接入模型';

  @override
  String get engineSearchDeepSeek => 'DeepSeek 搜索';

  @override
  String get engineSearchNewApi => '新版搜索 API';

  @override
  String get engineProviderDeleteBody => '将一并删除该渠道及其 API Key，正在用它的对话需切换模型。';

  @override
  String get engineProviderReadFailed => '无法读取模型渠道。确认主机已连接后重试。';

  @override
  String get engineProviderGone => '这个渠道已不在';

  @override
  String get engineProviderProtocol => '协议';

  @override
  String get engineProviderEnterKey => '填写 API Key';

  @override
  String get engineProviderIssues => '问题';

  @override
  String get engineProviderRejectedConfig => '引擎拒绝了部分配置';

  @override
  String get engineProviderConnection => '连接';

  @override
  String get engineProviderHeaders => '请求头（可选）';

  @override
  String get engineProviderHeadersWarning => '请求头会以明文保存，日志不会遮盖其内容。请将敏感凭据填入 API Key 或使用凭据引用。';

  @override
  String get engineProviderHeaderName => '名称';

  @override
  String get engineProviderHeaderValue => '值';

  @override
  String get engineProviderHeaderAdd => '添加请求头';

  @override
  String get engineProviderHeaderInvalidName => '名称仅限英文字母、数字和 HTTP 符号，不能含空格或冒号';

  @override
  String get engineProviderHeaderReserved => 'User-Agent 由引擎设置，请移除此请求头';

  @override
  String get engineProviderHeaderLocked => '由引擎管理，保留现有配置';

  @override
  String get engineProviderHeaderDuplicate => '此请求头名称已存在，大小写不作区分。';

  @override
  String get engineProviderHeaderInvalidValue => '值仅限单行 Latin-1 文本，不可含换行或控制字符（Tab 除外）';

  @override
  String get engineProviderDefaultUrl => '默认地址';

  @override
  String get engineProviderKeyNotRequired => '不需要';

  @override
  String get engineProviderNoModels => '此渠道尚未添加模型。';

  @override
  String get engineProviderWebConfigured => '该渠道在网页版配置，此处仅支持查看和删除';

  @override
  String get engineProviderDelete => '删除渠道';

  @override
  String get engineProviderConfigFile => '由引擎配置文件提供，无法在这里删除';

  @override
  String get engineProviderTesting => '正在测试';

  @override
  String get engineProviderTestConnection => '测试连接';

  @override
  String get engineProviderKeyFirst => '先填写 API Key';

  @override
  String get engineProviderNoDiscoveredModels => '服务未返回模型列表。可以手动输入模型 ID。';

  @override
  String get engineProviderNeedModel => '至少添加一个模型';

  @override
  String get engineProviderEdit => '编辑渠道';

  @override
  String get engineProviderAdd => '添加渠道';

  @override
  String get engineProviderBasicInfo => '基本信息';

  @override
  String get engineProviderNameHint => '比如：我的网关';

  @override
  String get engineProviderCompatibleProtocol => '兼容协议';

  @override
  String get engineProviderKeepStoredKey => '已保存，留空则不修改';

  @override
  String get engineProviderSaving => '正在保存';

  @override
  String get engineProviderWaitingEngine => '等待引擎连接';

  @override
  String get engineProviderFetchingModels => '正在获取模型';

  @override
  String get engineProviderFetchModels => '获取模型';

  @override
  String get engineProviderAddManually => '手动添加';

  @override
  String get engineProviderManualModel => '手动添加模型';

  @override
  String get engineProviderModelId => '模型 ID';

  @override
  String get engineProviderSelectModels => '选择模型';

  @override
  String get engineProviderSearchModels => '搜索模型';

  @override
  String get engineProviderDeselectAll => '全不选';

  @override
  String get engineProviderSelectAll => '全选';

  @override
  String get engineProviderNoMatchingModels => '未找到匹配的模型。试试其他关键词。';

  @override
  String get engineProviderAlreadyAdded => '已添加';

  @override
  String get engineProviderReady => '可用';

  @override
  String get engineProviderMissingKey => '缺少 API Key';

  @override
  String get engineProviderMisconfigured => '配置有误';

  @override
  String get engineProviderInactive => '未启用';

  @override
  String get engineProviderConfiguredInWeb => '网页版配置';

  @override
  String get engineProvidersTitle => '模型';

  @override
  String get engineProvidersNotConnected => '尚未连接引擎。';

  @override
  String get engineProvidersStartEngine => '引擎运行后可添加渠道';

  @override
  String get engineProvidersUnsupported => '暂时读不到自定义渠道';

  @override
  String get engineProvidersUnavailableBody => '主机未提供自定义渠道设置。请到插件页检查模型插件是否已加载，并确认主机上的 DSH 版本不低于 0.2.1。';

  @override
  String get engineProvidersNotConfiguredHere => '未在这台主机上配置';

  @override
  String get engineProvidersSigningIn => '正在登录…';

  @override
  String get engineProvidersSignInOrKey => '登录账号或填写 API Key';

  @override
  String get engineProvidersOfficial => '官方';

  @override
  String get engineProvidersChatGptOfficial => 'ChatGPT 官方订阅';

  @override
  String get engineSubscriptionReconnectAccount => '登录原账号';

  @override
  String get engineSubscriptionUseAnotherAccount => '使用其他账号';

  @override
  String get engineSubscriptionPlanNotEnabled => '此授权无法使用 ChatGPT 订阅模型。';

  @override
  String get engineSubscriptionRevocationUnconfirmed => '本机已退出，但未能确认 OpenAI 是否已撤销授权。';

  @override
  String get engineProvidersSubscription => '订阅';

  @override
  String get engineProvidersCustom => '自定义';

  @override
  String get engineProvidersCompatibleHint => 'OpenAI、Anthropic 兼容的服务';

  @override
  String get engineProvidersReadOnly => '引擎设置是只读的，无法添加';

  @override
  String get engineSubscriptionSignOutBody => '它的模型会从模型选择里移除。';

  @override
  String get engineSubscriptionNoModels => '暂无模型';

  @override
  String get engineSubscriptionModelsFailed => '无法读取模型';

  @override
  String get engineSubscriptionPreparing => '正在准备…';

  @override
  String get engineSubscriptionCancelled => '登录已取消';

  @override
  String get engineSubscriptionIncomplete => '登录没有完成';

  @override
  String get engineSubscriptionWaitingSignIn => '等待登录…';

  @override
  String get engineSubscriptionReopen => '重新打开';

  @override
  String get engineSubscriptionCode => '验证码';

  @override
  String get engineSubscriptionWaitingVerification => '等待验证…';

  @override
  String get engineSubscriptionCopyCode => '复制验证码';

  @override
  String get engineSubscriptionOpenVerification => '打开验证页';

  @override
  String get engineSubscriptionPasteRedirect => '粘贴跳转后的链接';

  @override
  String get engineSubscriptionPasteCode => '粘贴授权码';

  @override
  String get engineSubscriptionPasteHere => '粘贴到这里';

  @override
  String get engineSubscriptionConfirm => '确定';

  @override
  String get engineSubscriptionTryAgain => '再试一次';

  @override
  String engineAccountWelcome(String name) {
    return '欢迎，$name';
  }

  @override
  String engineLayerCount(int count) {
    return '$count 层';
  }

  @override
  String engineFieldDefaultValue(String value) {
    return '默认 $value';
  }

  @override
  String engineFieldDefaultValueUnit(String value, String unit) {
    return '默认 $value $unit';
  }

  @override
  String engineFieldCurrentValue(String value) {
    return '当前 $value';
  }

  @override
  String engineFieldRemoveItem(String name) {
    return '移除 $name';
  }

  @override
  String engineFieldAddItem(String item) {
    return '添加$item';
  }

  @override
  String engineFieldItemIndex(int index) {
    return '第 $index 项';
  }

  @override
  String engineFieldByteCount(int count) {
    return '$count 字节';
  }

  @override
  String engineFieldHours(String value) {
    return '$value 小时';
  }

  @override
  String engineFieldMinutes(String value) {
    return '$value 分钟';
  }

  @override
  String engineFieldSeconds(String value) {
    return '$value 秒';
  }

  @override
  String engineFieldMilliseconds(String value) {
    return '$value 毫秒';
  }

  @override
  String engineFieldPositiveMax(String max) {
    return '大于 0，不超过 $max';
  }

  @override
  String engineFieldMin(String min) {
    return '不小于 $min';
  }

  @override
  String engineFieldMaxBound(String max) {
    return '不超过 $max';
  }

  @override
  String engineFieldBelowMin(String min) {
    return '不能小于 $min';
  }

  @override
  String engineFieldAboveMax(String max) {
    return '不能大于 $max';
  }

  @override
  String engineFieldMultiple(String step) {
    return '需是 $step 的倍数';
  }

  @override
  String engineFieldMinCharacters(int count) {
    return '至少 $count 个字符';
  }

  @override
  String engineFieldMaxCharacters(int count) {
    return '最多 $count 个字符';
  }

  @override
  String engineSubagentUnavailableProvider(String provider) {
    return '$provider，当前不可用';
  }

  @override
  String engineProviderDeleteTitle(String name) {
    return '删除「$name」？';
  }

  @override
  String engineProviderDeleteFailed(String error) {
    return '无法删除：$error';
  }

  @override
  String engineProviderModelCount(int count) {
    return '模型，$count';
  }

  @override
  String engineProviderContext(String size) {
    return '上下文 $size';
  }

  @override
  String engineProviderTestPassed(int count) {
    return '连接正常，列出 $count 个模型';
  }

  @override
  String engineProviderCompletedUrl(String url) {
    return '已补全为 $url';
  }

  @override
  String engineProviderSaveFailed(String error) {
    return '无法保存：$error';
  }

  @override
  String engineProviderCandidateCount(int count) {
    return '共 $count 个';
  }

  @override
  String engineProviderAddModels(int count) {
    return '添加 $count 个模型';
  }

  @override
  String engineProviderModels(int count) {
    return '$count 个模型';
  }

  @override
  String engineProvidersSummary(int total, int ready) {
    return '$total 个渠道，$ready 个可用';
  }

  @override
  String engineProvidersAccount(String name) {
    return '账号，$name';
  }

  @override
  String engineProvidersSignedInAccount(String account) {
    return '已登录，$account';
  }

  @override
  String engineSubscriptionSignIn(String provider) {
    return '登录 $provider';
  }

  @override
  String engineSubscriptionSignOutTitle(String provider) {
    return '退出 $provider？';
  }

  @override
  String engineSubscriptionSignOutFailed(String error) {
    return '无法退出：$error';
  }

  @override
  String engineSubscriptionCodeSemantics(String code) {
    return '验证码 $code';
  }

  @override
  String engineFieldItemCount(int count) {
    return '$count 个';
  }

  @override
  String engineFieldUseCount(int count) {
    return '$count 次';
  }

  @override
  String engineFieldResultCount(int count) {
    return '$count 条';
  }

  @override
  String engineFieldMinCharactersDecimal(String bound) {
    return '至少 $bound 个字符';
  }

  @override
  String engineFieldMaxCharactersDecimal(String bound) {
    return '最多 $bound 个字符';
  }

  @override
  String engineFieldEnterPositiveRange(String max) {
    return '请填大于 0 且不超过 $max 的数';
  }

  @override
  String engineFieldEnterBoundedRange(String min, String max) {
    return '请填 $min–$max 之间的数';
  }

  @override
  String get engineModelTokenLimits => 'Token 上限';

  @override
  String get engineModelContextLength => '上下文长度';

  @override
  String get engineModelContextOverrideHint => '留空则用渠道默认值；调大后引擎按新值计算上下文占用与压缩。';

  @override
  String get engineModelMaxOutput => '最大输出';

  @override
  String engineModelDefaultSize(String size) {
    return '默认 $size';
  }

  @override
  String get engineModelCapabilities => '能力';

  @override
  String get engineModelInputType => '输入类型';

  @override
  String get engineModelInputText => '文本';

  @override
  String get engineModelInputTextImage => '文本和图片';

  @override
  String get engineModelThinking => '思考';

  @override
  String get engineModelVision => '识图';

  @override
  String get engineModelLevels => '可选档位';

  @override
  String get engineModelNeedLevel => '至少选一个档位';

  @override
  String get engineFieldEditOnWeb => '在网页版编辑此项';

  @override
  String get engineSettingsHostChanged => '主机已切换。请重新打开设置，再修改当前主机的选项。';

  @override
  String get engineSecretTargetChanged => '当前凭据项已变化。请重新打开这一项，再修改。';

  @override
  String engineSettingsGroupCount(int count) {
    return '$count 项';
  }

  @override
  String get engineGeneralFoldedReplies => '收起后显示的回复';

  @override
  String get engineGeneralFoldedAll => '全部回复';

  @override
  String get engineGeneralFoldedFinal => '仅最终回答';

  @override
  String get engineGeneralParallelUploads => '同时上传的文件数';

  @override
  String get enginePersonaTitle => '人设';

  @override
  String get enginePersonaPrefix => '人设前缀';

  @override
  String get enginePersonaSuffix => '人设后缀';

  @override
  String get enginePersonaFooter => '这两段文字分别加在系统提示词的开头和结尾，下一轮生效。可以用双花括号引用变量；请核对变量名，写错会导致请求失败。';

  @override
  String get engineActionCards => '个性化推荐';

  @override
  String get engineActionCardsHint => '回答下方给出推荐卡片';

  @override
  String get featuresCordisSubtitle => '动态插件，引擎重启后清空';

  @override
  String get featuresCordisUnavailable => '这个连接看不到 Cordis';

  @override
  String get featuresCordisRemoteUnavailable => '经 DSH Remote 中转时不可用';

  @override
  String get featuresCordisReadFailed => '无法读取插件，请重试。';

  @override
  String get featuresCordisEmpty => '当前主机没有动态插件。';

  @override
  String get featuresCordisEmptyHint => '插件创建后会出现在这里';

  @override
  String get featuresCurrentChat => '当前对话';

  @override
  String get featuresOtherChats => '其他对话';

  @override
  String featuresPresetDefaultSet(String name) {
    return '新对话将使用「$name」';
  }

  @override
  String get featuresPresetDefaultFailed => '无法设为默认';

  @override
  String featuresPresetDeleteTitle(String name) {
    return '删除「$name」？';
  }

  @override
  String get featuresPresetDeleteHint => '新对话不能再选它，已开始的对话不受影响。';

  @override
  String get featuresDeleted => '已删除';

  @override
  String get featuresDeleteFailed => '无法删除';

  @override
  String get featuresPresetAlreadyDefault => '已是新对话默认';

  @override
  String get featuresPresetSetDefault => '设为新对话默认';

  @override
  String get featuresPresetViewConfig => '查看配置';

  @override
  String get featuresPresetDuplicate => '复制为新预设';

  @override
  String get featuresPresetDefaultDeleteHint => '先把别的预设设为新对话默认';

  @override
  String get featuresAgentPresets => 'Agent 预设';

  @override
  String get featuresAgentPresetsSubtitle => '新对话的工具与工作方式';

  @override
  String get featuresNew => '新建';

  @override
  String get featuresPresetsReadFailed => '无法读取 Agent 预设，请重试。';

  @override
  String get featuresLoadFailed => '加载失败，请重试。';

  @override
  String get featuresNewChatDefault => '新对话默认';

  @override
  String get featuresEmptyDocument => '（空）';

  @override
  String get featuresReadFailed => '无法读取，请重试。';

  @override
  String featuresTodayTime(String time) {
    return '今天 $time';
  }

  @override
  String featuresTomorrowTime(String time) {
    return '明天 $time';
  }

  @override
  String featuresYesterdayTime(String time) {
    return '昨天 $time';
  }

  @override
  String featuresScheduleSummaryNext(String rule, String time) {
    return '$rule，下次 $time';
  }

  @override
  String get featuresEnded => '已结束';

  @override
  String featuresScheduleSummaryEnded(String time) {
    return '已结束，$time 运行过';
  }

  @override
  String featuresJobElapsed(String span) {
    return '已运行 $span';
  }

  @override
  String featuresJobDuration(String span) {
    return '用时 $span';
  }

  @override
  String get featuresPermissionReadOnly => '仅可查看';

  @override
  String get featuresPermissionWorkspaceWrite => '工作区内修改';

  @override
  String get featuresPermissionFullAccess => '完全权限';

  @override
  String get featuresPermissionAutoReview => '自动审查';

  @override
  String get featuresPermissionCustom => '自定义';

  @override
  String get featuresPermissionReadOnlyHint => '只看文件，不做修改';

  @override
  String get featuresPermissionWorkspaceWriteHint => '可改工作区内的文件，越界先问你';

  @override
  String get featuresPermissionFullAccessHint => '不再确认，直接执行';

  @override
  String get featuresPermissionAutoReviewHint => '由模型逐次审查，拿不准再问你';

  @override
  String get featuresPresetStandard => '标准模式';

  @override
  String get featuresPresetPtc => 'PTC 模式';

  @override
  String get featuresPresetMinimal => '极简模式';

  @override
  String get featuresPresetCreator => '创造模式';

  @override
  String get featuresPresetStandardDescription => '代码、文件和资料，适合大多数任务';

  @override
  String get featuresPresetPtcDescription => '批量调用工具，再筛选、统计、汇总';

  @override
  String get featuresPresetMinimalDescription => '只用终端和读图，适合测试对比';

  @override
  String get featuresPresetCreatorDescription => '让 Agent 写插件，定制 DSH 本身';

  @override
  String featuresHostUnreachable(String name) {
    return '连不上「$name」';
  }

  @override
  String featuresHostConnecting(String name) {
    return '正在连接「$name」…';
  }

  @override
  String get featuresJobs => '后台任务';

  @override
  String get featuresJobsSubtitle => '引擎重启后清空';

  @override
  String get featuresJobsReadFailed => '无法读取后台任务，请重试。';

  @override
  String get featuresJobsEmpty => '当前没有后台任务。';

  @override
  String get featuresJobsEmptyHint => '开发服务器这类命令会在这里';

  @override
  String featuresJobsEndedCount(int count) {
    return '已结束，$count';
  }

  @override
  String get featuresJobStopTitle => '停止这个任务？';

  @override
  String get featuresJobAlreadyEnded => '任务已经结束了';

  @override
  String get featuresJobStopFailed => '无法停止';

  @override
  String get featuresJobOutput => '任务输出';

  @override
  String get featuresOutput => '输出';

  @override
  String featuresJobRecentLines(int count) {
    return '最近 $count 行';
  }

  @override
  String get featuresJobOutputSubject => 'DSH 任务输出';

  @override
  String get featuresJobOutputReadFailed => '无法读取输出，请重试。';

  @override
  String get featuresJobOutputWaiting => '等待输出…';

  @override
  String get featuresJobOutputEmpty => '此任务尚未产生输出。';

  @override
  String get featuresPermissionAutoTitle => '开启自动审查？';

  @override
  String get featuresPermissionAutoWarning => '每次操作由模型判断放不放行，可能误判。';

  @override
  String get featuresSwitchFailed => '无法切换';

  @override
  String get featuresPermissions => '权限';

  @override
  String get featuresPermissionsSubtitle => '设置 AI 执行命令或修改文件前是否需要确认';

  @override
  String get featuresPermissionsReadFailed => '无法读取权限设置，请重试。';

  @override
  String get featuresPermissionCustomHint => '当前使用自定义权限。选择预设会替换现有配置。';

  @override
  String get featuresModuleInstructions => '工作区指令加载';

  @override
  String get featuresModuleTime => '时间感知';

  @override
  String get featuresModuleBash => 'Bash 命令工具';

  @override
  String get featuresModulePersistentBash => '持久 Bash 工具';

  @override
  String get featuresModulePowerShell => 'PowerShell 命令工具';

  @override
  String get featuresModuleFiles => '文件读写工具';

  @override
  String get featuresModuleFileSearch => '文件搜索工具';

  @override
  String get featuresModuleJobs => '后台任务工具';

  @override
  String get featuresModuleSchedule => '自动化任务工具';

  @override
  String get featuresModuleLocalSkills => '本地技能加载';

  @override
  String get featuresModuleSkillTool => '技能加载工具';

  @override
  String get featuresModuleGoalCommand => '目标管理命令';

  @override
  String get featuresModuleGoalTool => '目标管理工具';

  @override
  String get featuresModulePlan => '计划模式';

  @override
  String get featuresModuleCompaction => '上下文压缩';

  @override
  String get featuresModuleCompactCommand => '上下文压缩命令';

  @override
  String get featuresModuleAskUser => '向用户提问工具';

  @override
  String get featuresModuleTodo => '待办清单工具';

  @override
  String get featuresModuleWeb => '网页搜索与读取工具';

  @override
  String get featuresModulePresent => '文件交付工具';

  @override
  String get featuresModuleCordis => '插件 API 查询工具';

  @override
  String get featuresModuleSubagent => '子代理委派工具';

  @override
  String get featuresModuleSubagentControl => '子代理控制工具';

  @override
  String get featuresModuleWorkflow => '工作流工具';

  @override
  String get featuresModulePluginManager => '插件管理工具';

  @override
  String get featuresModulePluginMarket => '插件市场工具';

  @override
  String get featuresModuleToolCalls => '工具调用方式';

  @override
  String get featuresModuleTerminal => '持久终端服务';

  @override
  String get featuresModulePersona => '智能体角色设定';

  @override
  String get featuresGroupDelegation => '子代理委派';

  @override
  String get featuresGroupTerminal => '持久终端';

  @override
  String get featuresPresetIdRequired => '请输入预设标识。';

  @override
  String get featuresPresetIdLength => '预设标识最多 40 个字符。';

  @override
  String get featuresPresetIdFormat => '预设标识只能包含小写字母、数字和连字符。';

  @override
  String get featuresPresetIdTaken => '此标识已被使用，请换一个。';

  @override
  String featuresPresetCopyName(String name) {
    return '$name 副本';
  }

  @override
  String get featuresPresetBasedOn => '基于';

  @override
  String get featuresNameRequired => '请输入名称。';

  @override
  String get featuresCreatorOpenFailed => '无法打开创造模式';

  @override
  String get featuresPresetNameHint => '比如：代码审查';

  @override
  String get featuresPresetId => '标识';

  @override
  String get featuresPresetIdHint => '小写字母、数字和连字符';

  @override
  String get featuresPresetDescription => '说明';

  @override
  String get featuresPresetDescriptionHint => '一句话说明它适合做什么';

  @override
  String get featuresPresetConfigReadFailed => '无法读取预设配置，请重试。';

  @override
  String get featuresPresetCreateTitle => '新建 Agent 预设';

  @override
  String get featuresPresetDuplicateTitle => '复制 Agent 预设';

  @override
  String get featuresPresetEditTitle => '编辑 Agent 预设';

  @override
  String get featuresCreatorOpening => '正在打开创造模式';

  @override
  String get featuresWaitingEngine => '等待引擎连接';

  @override
  String get featuresCreatorUnavailable => '创造模式不可用';

  @override
  String get featuresPresetStartUpdate => '开始更新';

  @override
  String get featuresPresetStartCreate => '开始创建';

  @override
  String get featuresPresetSystemPrompt => '系统提示';

  @override
  String get featuresPresetSystemPromptHint => '你是谁、怎么工作';

  @override
  String get featuresPresetReplaceSystemPrompt => '完整替换系统提示';

  @override
  String get featuresPresetTools => '工具';

  @override
  String get featuresSkills => '技能';

  @override
  String get featuresPresetContextModes => '上下文与模式';

  @override
  String get featuresCronMinute => '分钟';

  @override
  String get featuresCronHour => '小时';

  @override
  String get featuresDate => '日期';

  @override
  String get featuresCronMonth => '月份';

  @override
  String get featuresCronWeekday => '星期';

  @override
  String get featuresCronRequired => '填写 5 段 Cron 表达式';

  @override
  String get featuresCronWhitespace => '首尾不能有空格';

  @override
  String featuresCronFieldCount(int count) {
    return '需要 5 段，现在是 $count 段';
  }

  @override
  String featuresCronInvalidField(int index, String name) {
    return '第 $index 段（$name）写法不对';
  }

  @override
  String get featuresWeekdayMon => '一';

  @override
  String get featuresWeekdayTue => '二';

  @override
  String get featuresWeekdayWed => '三';

  @override
  String get featuresWeekdayThu => '四';

  @override
  String get featuresWeekdayFri => '五';

  @override
  String get featuresWeekdaySat => '六';

  @override
  String get featuresWeekdaySun => '日';

  @override
  String get featuresMonthJan => '一月';

  @override
  String get featuresMonthFeb => '二月';

  @override
  String get featuresMonthMar => '三月';

  @override
  String get featuresMonthApr => '四月';

  @override
  String get featuresMonthMay => '五月';

  @override
  String get featuresMonthJun => '六月';

  @override
  String get featuresMonthJul => '七月';

  @override
  String get featuresMonthAug => '八月';

  @override
  String get featuresMonthSep => '九月';

  @override
  String get featuresMonthOct => '十月';

  @override
  String get featuresMonthNov => '十一月';

  @override
  String get featuresMonthDec => '十二月';

  @override
  String featuresWeekdayName(String day) {
    return '周$day';
  }

  @override
  String featuresCronWeekdayRange(String first, String last) {
    return '$first至$last';
  }

  @override
  String featuresCronEveryDay(String months) {
    return '每天$months';
  }

  @override
  String featuresCronMonthDays(String days, String months) {
    return '每月 $days 日$months';
  }

  @override
  String featuresCronMonthDaysAndWeekdays(String days, String weekdays, String months) {
    return '每月 $days 日且$weekdays$months';
  }

  @override
  String featuresCronMonthDaysOrWeekdays(String days, String weekdays, String months) {
    return '每月 $days 日或$weekdays$months';
  }

  @override
  String featuresCronHourRange(String first, String last) {
    return '$first 至 $last';
  }

  @override
  String get featuresEveryMinute => '每分钟';

  @override
  String featuresCronEveryMinutes(int count) {
    return '每 $count 分钟';
  }

  @override
  String get featuresEveryHour => '每小时';

  @override
  String featuresCronHourlyMinutes(String minutes) {
    return '每小时的第 $minutes 分钟';
  }

  @override
  String featuresCronHoursEveryMinute(String hours) {
    return '$hours 点的每分钟';
  }

  @override
  String featuresCronHoursEveryMinutes(String hours, int count) {
    return '$hours 点内每 $count 分钟';
  }

  @override
  String featuresCronEveryHours(int count) {
    return '每 $count 小时';
  }

  @override
  String featuresCronHoursMinutes(String hours, String minutes) {
    return '$hours 点的第 $minutes 分钟';
  }

  @override
  String get featuresRepeatDaily => '每天';

  @override
  String get featuresRepeatWeekdays => '工作日';

  @override
  String get featuresRepeatWeekly => '每周';

  @override
  String get featuresRepeatMonthly => '每月';

  @override
  String get featuresRepeatInterval => '间隔';

  @override
  String get featuresRepeatOnce => '仅一次';

  @override
  String get featuresRepeatAdvanced => '高级';

  @override
  String get featuresRepeatCustom => '自定义';

  @override
  String get featuresIntervalSeconds => '秒';

  @override
  String get featuresZoneUnavailable => '时区不可用';

  @override
  String get featuresChooseDay => '至少选一天';

  @override
  String get featuresIntervalMinimum => '间隔至少为 1';

  @override
  String get featuresMinimumMinute => '至少 1 分钟';

  @override
  String get featuresTimeDoesNotExist => '这个时间在该时区不存在';

  @override
  String get featuresChooseFutureTime => '选一个以后的时间';

  @override
  String get featuresCronNeverRuns => '这个表达式不会运行';

  @override
  String featuresRuleDaily(String time) {
    return '每天 $time';
  }

  @override
  String featuresRuleWeekdays(String time) {
    return '每个工作日 $time';
  }

  @override
  String featuresRuleWeekends(String time) {
    return '每个周末 $time';
  }

  @override
  String featuresRuleWeekly(String days, String time) {
    return '每周$days $time';
  }

  @override
  String featuresRuleMonthly(String days, String time) {
    return '每月 $days 日 $time';
  }

  @override
  String get featuresRepeat => '重复';

  @override
  String get featuresChat => '对话';

  @override
  String get featuresWorkspace => '工作区';

  @override
  String get featuresInstructionRequired => '填写指令';

  @override
  String featuresScheduleSaveError(String reason) {
    return '无法保存：$reason';
  }

  @override
  String featuresScheduleCreateError(String reason) {
    return '无法创建：$reason';
  }

  @override
  String get featuresScheduleNameHint => '比如：每日站会提醒';

  @override
  String get featuresScheduleInstruction => '指令';

  @override
  String get featuresScheduleInstructionHint => '比如：整理昨天的提交，发我摘要';

  @override
  String get featuresScheduleRunTime => '运行时间';

  @override
  String get featuresScheduleOpenChat => '去对话里看看';

  @override
  String get featuresScheduleEditTitle => '编辑自动化任务';

  @override
  String get featuresScheduleCreateTitle => '新建自动化任务';

  @override
  String get featuresScheduleSaving => '正在保存';

  @override
  String get featuresScheduleCreating => '正在对话里创建';

  @override
  String get featuresTime => '时间';

  @override
  String get featuresTimeZone => '时区';

  @override
  String get featuresScheduleRunLocation => '在哪里运行';

  @override
  String get featuresModel => '模型';

  @override
  String get featuresRequestRefused => '引擎没有接受这个请求';

  @override
  String get featuresScheduleNotFound => '这个任务已经不在了';

  @override
  String get featuresScheduleEndedError => '任务已结束，不能再改';

  @override
  String get featuresScheduleConflict => '任务刚被改过，返回后再试';

  @override
  String get featuresScheduleInvalidPrompt => '名称和指令不能为空，名称最多 120 字';

  @override
  String get featuresScheduleInvalidTime => '运行时间不对';

  @override
  String get featuresScheduleIntervalTooShort => '间隔至少 1 分钟';

  @override
  String get featuresScheduleTimeOutOfRange => '时间超出范围';

  @override
  String get featuresScheduleSubagentError => '这个对话收不到自动化任务';

  @override
  String get featuresEvery => '每';

  @override
  String get featuresCronExpression => 'Cron 表达式';

  @override
  String get featuresCronFieldGuide => '分  时  日  月  周';

  @override
  String featuresZoneTimeSuffix(String city) {
    return '（$city时间）';
  }

  @override
  String get featuresScheduleNextLocal => '接下来（本机时间）';

  @override
  String get featuresScheduleNext => '接下来';

  @override
  String featuresMonthDayChoice(int day) {
    return '$day 日';
  }

  @override
  String get featuresZonesCommon => '常用';

  @override
  String get featuresZonesAll => '全部';

  @override
  String get featuresZoneSearchHint => '搜索城市、时区或 UTC 偏移';

  @override
  String get featuresZonesNoMatch => '未找到匹配的时区。试试城市名或时区名称。';

  @override
  String get featuresZoneUTC => '协调世界时';

  @override
  String get featuresZoneShanghai => '上海';

  @override
  String get featuresZoneUrumqi => '乌鲁木齐';

  @override
  String get featuresZoneHongKong => '香港';

  @override
  String get featuresZoneMacau => '澳门';

  @override
  String get featuresZoneTaipei => '台北';

  @override
  String get featuresZoneTokyo => '东京';

  @override
  String get featuresZoneSeoul => '首尔';

  @override
  String get featuresZoneSingapore => '新加坡';

  @override
  String get featuresZoneKualaLumpur => '吉隆坡';

  @override
  String get featuresZoneBangkok => '曼谷';

  @override
  String get featuresZoneHoChiMinh => '胡志明市';

  @override
  String get featuresZoneJakarta => '雅加达';

  @override
  String get featuresZoneManila => '马尼拉';

  @override
  String get featuresZoneKolkata => '加尔各答';

  @override
  String get featuresZoneDubai => '迪拜';

  @override
  String get featuresZoneJerusalem => '耶路撒冷';

  @override
  String get featuresZoneLondon => '伦敦';

  @override
  String get featuresZoneDublin => '都柏林';

  @override
  String get featuresZoneLisbon => '里斯本';

  @override
  String get featuresZoneParis => '巴黎';

  @override
  String get featuresZoneBerlin => '柏林';

  @override
  String get featuresZoneMadrid => '马德里';

  @override
  String get featuresZoneRome => '罗马';

  @override
  String get featuresZoneAmsterdam => '阿姆斯特丹';

  @override
  String get featuresZoneZurich => '苏黎世';

  @override
  String get featuresZoneStockholm => '斯德哥尔摩';

  @override
  String get featuresZoneWarsaw => '华沙';

  @override
  String get featuresZoneAthens => '雅典';

  @override
  String get featuresZoneIstanbul => '伊斯坦布尔';

  @override
  String get featuresZoneMoscow => '莫斯科';

  @override
  String get featuresZoneCairo => '开罗';

  @override
  String get featuresZoneJohannesburg => '约翰内斯堡';

  @override
  String get featuresZoneLagos => '拉各斯';

  @override
  String get featuresZoneNewYork => '纽约';

  @override
  String get featuresZoneToronto => '多伦多';

  @override
  String get featuresZoneChicago => '芝加哥';

  @override
  String get featuresZoneDenver => '丹佛';

  @override
  String get featuresZonePhoenix => '凤凰城';

  @override
  String get featuresZoneLosAngeles => '洛杉矶';

  @override
  String get featuresZoneVancouver => '温哥华';

  @override
  String get featuresZoneAnchorage => '安克雷奇';

  @override
  String get featuresZoneMexicoCity => '墨西哥城';

  @override
  String get featuresZoneBogota => '波哥大';

  @override
  String get featuresZoneLima => '利马';

  @override
  String get featuresZoneSantiago => '圣地亚哥';

  @override
  String get featuresZoneSaoPaulo => '圣保罗';

  @override
  String get featuresZoneBuenosAires => '布宜诺斯艾利斯';

  @override
  String get featuresZoneHonolulu => '檀香山';

  @override
  String get featuresZoneAuckland => '奥克兰';

  @override
  String get featuresZoneSydney => '悉尼';

  @override
  String get featuresZoneMelbourne => '墨尔本';

  @override
  String get featuresZoneBrisbane => '布里斯班';

  @override
  String get featuresZonePerth => '珀斯';

  @override
  String get featuresScheduleCreated => '已创建';

  @override
  String get featuresSchedulesReadFailed => '无法读取自动化任务，请重试。';

  @override
  String get featuresSchedulesEmpty => '尚未创建自动化任务。';

  @override
  String get featuresSchedulesEmptyHint => '到点自动发进对话，替你跑一遍';

  @override
  String get featuresScheduleNewTask => '新建任务';

  @override
  String get featuresSchedulesNoMatch => '未找到匹配的任务。试试其他关键词。';

  @override
  String get featuresSchedulesNoActive => '没有开启中的任务';

  @override
  String get featuresSchedulesNoEnded => '没有已结束的任务';

  @override
  String get featuresSchedules => '自动化任务';

  @override
  String get featuresSchedulesSubtitle => '到点自动发进原来的对话';

  @override
  String get featuresSchedulesSearch => '搜索任务';

  @override
  String featuresSchedulesAllCount(int count) {
    return '全部 $count';
  }

  @override
  String get featuresScheduleUntitled => '未命名任务';

  @override
  String get featuresScheduleSent => '已发进对话';

  @override
  String get featuresView => '查看';

  @override
  String get featuresSendFailed => '无法发送';

  @override
  String get featuresScheduleDeleteTitle => '删除这个任务？';

  @override
  String get featuresScheduleDeleteHint => '会停止之后的运行，并删掉它的运行记录。原来的对话不受影响。';

  @override
  String get featuresScheduleDeleted => '任务已删除';

  @override
  String get featuresScheduleActive => '已开启';

  @override
  String get featuresScheduleRun => '运行';

  @override
  String get featuresScheduleNextRun => '下次';

  @override
  String get featuresScheduleLastRun => '上次';

  @override
  String get featuresScheduleRule => '规则';

  @override
  String get featuresScheduleLinkedChat => '关联对话';

  @override
  String get featuresScheduleChatDeleted => '对话已删除';

  @override
  String get featuresScheduleEdit => '编辑任务';

  @override
  String get featuresScheduleRunNow => '立即运行';

  @override
  String get featuresScheduleHistory => '运行记录';

  @override
  String get featuresScheduleNeverRun => '此任务尚未运行。';

  @override
  String get featuresScheduleHistoryUnavailable => '记录不可用';

  @override
  String get featuresScheduleHistoryReadFailed => '无法读取运行记录，请重试。';

  @override
  String get featuresScheduleDelete => '删除任务';

  @override
  String featuresExportSavedTo(String path) {
    return '已存到 $path';
  }

  @override
  String get featuresExportTitle => '导出对话日志';

  @override
  String get featuresExportSubtitle => '打包成一个 ZIP，用于反馈或备份';

  @override
  String get featuresExportUnavailable => '这个连接导不了';

  @override
  String get featuresExportRemoteHint => '经 DSH Remote 中转时拿不到日志，可以在电脑上的网页版导出';

  @override
  String get featuresExportShareHint => '附在问题反馈里，或发给自己';

  @override
  String get featuresExportSaveDownloads => '存到「下载」';

  @override
  String get featuresExportDownloadsHint => '存进 下载/DSH-Go';

  @override
  String get featuresExportContents => '含这个对话和子代理的全部记录与附件';

  @override
  String get featuresSkillUseHere => '在对话里用';

  @override
  String get featuresSkillUseNew => '新对话里用';

  @override
  String get featuresSkillsCallHint => '输入 /技能名 调用';

  @override
  String get featuresSkillsReadFailed => '无法读取技能，请重试。';

  @override
  String get featuresSkillsEmpty => '当前对话未加载技能。';

  @override
  String get featuresSkillsEmptyHint => '放进 .dsh/skills 的技能会出现在这里';

  @override
  String get featuresSkillsSourceHint => '来自项目和 ~/.dsh 下的 skills 目录';

  @override
  String featuresSkillUsage(String usage) {
    return '适用：$usage';
  }

  @override
  String get featuresSkillManual => '仅手动';

  @override
  String featuresArtifactsSemantic(int count) {
    return '产出的文件，共 $count 个，查看全部';
  }

  @override
  String get featuresArtifactsTitle => '产出的文件';

  @override
  String featuresArtifactsAllCount(int count) {
    return '全部 $count 个';
  }

  @override
  String featuresArtifactsCount(int count) {
    return '$count 个';
  }

  @override
  String get featuresArtifactsNoFiles => '还没有文件';

  @override
  String featuresArtifactsTotal(int count) {
    return '$count 个文件，交付的和生成的';
  }

  @override
  String get featuresArtifactsEmpty => '当前对话尚未生成文件。';

  @override
  String get featuresArtifactsEmptyHint => 'AI 交付或生成的文件会出现在这里';

  @override
  String get featuresListSeparator => '、';

  @override
  String featuresErrorReason(String title, String reason) {
    return '$title：$reason';
  }

  @override
  String featuresYearDate(int year, String date) {
    return '$year年$date';
  }

  @override
  String featuresDateWeekdayTime(String date, String week, String time) {
    return '$date $week $time';
  }

  @override
  String featuresOnceDescription(String rule, String date, String time) {
    return '$rule，$date $time';
  }

  @override
  String featuresCronMonthSuffix(String months) {
    return '（$months）';
  }

  @override
  String featuresRuleIntervalSeconds(int count) {
    return '每 $count 秒';
  }

  @override
  String featuresRuleIntervalMinutes(int count) {
    return '每 $count 分钟';
  }

  @override
  String featuresRuleIntervalHours(int count) {
    return '每 $count 小时';
  }

  @override
  String featuresSchedulesActiveCount(int count) {
    return '已开启 $count';
  }

  @override
  String featuresSchedulesEndedCount(int count) {
    return '已结束 $count';
  }

  @override
  String featuresScheduleRetention(int days, int count) {
    return '只保留最近 $days 天、最多 $count 条';
  }

  @override
  String featuresScheduleRetentionUnknown(int days) {
    return '只保留最近 $days 天、最多 — 条';
  }

  @override
  String featuresArtifactsDeliveredTurn(int turn) {
    return '第 $turn 轮，交付';
  }

  @override
  String featuresArtifactsGeneratedTurn(int turn) {
    return '第 $turn 轮，生成';
  }

  @override
  String featuresPresetCreateRequest(String name, String id, String directory) {
    return '新建 Agent 预设「$name」（$id）：在工作区写下这两个文件（内容原样），再用 plugin_manager 的 install_bundle 安装 `$directory` 目录。只做这些。\n\n';
  }

  @override
  String featuresPresetUpdateRequest(String name, String id, String replacing, String directory) {
    return '更新 Agent 预设「$name」（$id）：在工作区写下这两个文件（内容原样），用 plugin_manager 先移除组合包 `$replacing`，再用 install_bundle 安装 `$directory` 目录。只做这些。\n\n';
  }

  @override
  String featuresZoneThisPhone(String city) {
    return '$city，本机';
  }

  @override
  String get featuresPermissionResetHint => '新对话的默认权限已失效';

  @override
  String get featuresPermissionResetDefault => '恢复默认';

  @override
  String get feelSection => '声音与触感';

  @override
  String get feelHaptics => '触感反馈';

  @override
  String get feelHapticsHint => '点按或切换时轻微振动。任务完成、等待确认、提问和出错时，振动方式各不相同。';

  @override
  String get feelStreamHaptics => '显示回复时振动';

  @override
  String get feelStreamHapticsHint => '回复逐字显示时轻微振动。换段、显示代码和调用工具时，振动节奏有所变化。';

  @override
  String get feelStreamHapticsCoarse => '此设备不支持连续的轻微振动，仍会在点按、切换和任务完成时提供振动反馈。';

  @override
  String get feelSounds => '界面音效';

  @override
  String get feelSoundsHint => '发送消息、收到回复、任务状态变化和操作界面时播放提示音。音量跟随媒体音量，手机静音或振动时不播放。';

  @override
  String get feelSoundsHintIos => '发送消息、回复结束、任务状态变化和操作界面时播放提示音。音量跟随铃声音量，静音时不播放。';

  @override
  String get feelLaunchSound => '启动音';

  @override
  String get feelLaunchSoundHint => '应用启动时播放短提示音';

  @override
  String get searchKwFeelHaptics => '震动,振动,触感,触觉,马达,线性马达,haptic';

  @override
  String get searchKwFeelSounds => '声音,音效,提示音,完成提示,静音,音量,媒体音量,铃声,sound';

  @override
  String get searchKwFeelLaunchSound => '启动音,开机音,启动音效,启动动画,开屏,launch sound';

  @override
  String get fileImageName => '图片';

  @override
  String get fileSharedText => '分享的文字.txt';

  @override
  String get fileChatFallback => '对话';

  @override
  String get fileUploadToHost => '传文件到电脑';

  @override
  String get fileUploadToHostHint => '把原文件上传到电脑上这个对话的工作区，不压缩。';

  @override
  String fileUploadProgress(int done, int total, String name) {
    return '正在传 $done/$total：$name';
  }

  @override
  String fileUploadDone(String names) {
    return '已传到电脑：$names';
  }

  @override
  String get fileUploadFailed => '文件未能上传到电脑。请检查连接后重试。';

  @override
  String get fileSharingTitle => 'Ubuntu 目录共享';

  @override
  String get fileSharingWorkspaceTitle => '开放工作区共享';

  @override
  String get fileSharingWorkspaceHint => '授权后，其他应用可以读写 /root/workspace。即使引擎正在运行，授权仍然有效。';

  @override
  String get fileSharingWorkspaceActive => '已开放：外部支持 SAF 的应用可读写 /root/workspace。';

  @override
  String get fileSharingRootMaintenanceTitle => 'Ubuntu 根目录（维护模式）';

  @override
  String get fileSharingRootMaintenanceHint => '停止引擎并暂时禁止启动。获准的文件管理器可以修改整个 Linux 环境，仅在修复时使用。';

  @override
  String get fileSharingRootMaintenanceActive => '已开启维护模式：引擎启动已锁定，用完请及时关闭。';

  @override
  String get fileSharingOpenFilesTitle => '在文件管理器中查看';

  @override
  String get fileSharingOpenFilesHint => '请在手机的文件选择器中打开。用 USB 把手机连到电脑时，不会显示此目录。';

  @override
  String get fileSharingWorking => '处理中…';

  @override
  String get fileSharingEnableRootTitle => '开启 Ubuntu 根目录维护模式？';

  @override
  String get fileSharingEnableRootBody =>
      '开启后将先彻底停止 Ubuntu 与 DSH 引擎，维护期间会锁定引擎启动入口，防止外部修改系统文件时冲突。\n\n完整 rootfs（含系统库、脚本和配置目录）将通过 SAF 对你授权的外部文件管理器开放读写。抢修或替换文件完成后，请立即关闭维护模式恢复启动。';

  @override
  String get fileSharingEnableRootConfirm => '停机并开启维护模式';

  @override
  String get fileSharingBannerTitle => 'Ubuntu 根目录维护模式已开启';

  @override
  String get fileSharingBannerBody => '维护模式已禁止启动引擎，获准的文件管理器可以读写整个 Linux 环境。修复后请关闭维护模式。';

  @override
  String get fileSharingBannerOpen => '挂载说明';

  @override
  String get fileSharingBannerExitAndStart => '关闭并恢复启动';

  @override
  String get fileSharingMountGuideTitle => '如何挂载 DSH Go 目录';

  @override
  String get fileSharingMountGuideBody =>
      '当前系统未提供原生文件选择器入口（常见于部分国产定制系统），请使用支持 SAF 的外部文件管理器手动挂载：\n\n1. 打开 MT 管理器或 Material Files\n2. 在侧边栏选择「添加本地存储」/「存储访问框架」\n3. 在列表中选择「DSH Go」对应的工作区或根目录完成授权\n\n提示：电脑通过 USB（MTP）连接手机时不会显示此目录；关闭上方开关后会立即断开旧书签权限。';

  @override
  String get fileSharingMountGuideEnableFirst => '请先开启「开放工作区共享」或「Ubuntu 根目录（维护模式）」，再前往外部文件管理器挂载。';

  @override
  String get fileSharingFailureAction => '根目录维护模式';

  @override
  String get fileSharingEngineLocked => '根目录维护模式已开启（已锁定启动）';

  @override
  String get fileSharingUnavailable => '当前版本不支持 Ubuntu 目录共享，请更新 App。';

  @override
  String get fileSharingSaveFailed => '保存共享开关失败，请稍后重试。';

  @override
  String get fileSharingErrorLocked => '根目录维护模式已开启，请先关闭维护模式再启动引擎。';

  @override
  String get fileSharingErrorFailed => '操作未完成。请查看本机引擎的状态和日志。';

  @override
  String get harmonyUnknownResults => '有工具调用中断、结果未知（可能已执行）。先处理它们，才能继续在此对话调用工具。';

  @override
  String get harmonyUnknownResultsReview => '处理';

  @override
  String get harmonyUnknownResultsTitle => '这些工具调用的结果未知';

  @override
  String harmonyUnknownResultsBody(String tools) {
    return '$tools\n\n等待结果时应用中断，上述操作可能已执行，建议先核实（例如文件是否已改）。\n\n选择继续不会重跑这些调用，也不会将它们记为成功。';
  }

  @override
  String get harmonyUnknownResultsContinue => '继续这个对话';

  @override
  String get harmonyUnknownResultsChanged => '情况变了，请再看一遍。';

  @override
  String get harmonyUnknownResultsFailed => '未能记录你的确认。请再试一次。';

  @override
  String get harmonyCallsNotRecorded => '本机引擎无法记录工具状态，工具调用已暂停，请重启引擎后重试。';

  @override
  String get harmonyAccessSubtitle => '各项功能用到的系统权限';

  @override
  String get harmonyNotifyWhy => '应用在运行时，回复跑完、需要确认会提醒你';

  @override
  String get harmonyBackgroundSubtitle => '应用离开屏幕后，本机的对话很快会暂停';

  @override
  String get harmonyBackgroundAway => '离开屏幕后';

  @override
  String get harmonyBackgroundLocal => '进行中的对话短暂运行后会随应用暂停（时长由系统决定），切回 App 后会尽量续跑';

  @override
  String get harmonyBackgroundRemoteTitle => '已连接的远程主机';

  @override
  String get harmonyBackgroundRemote => '上面的回复继续跑，不受影响';

  @override
  String get harmonyBackgroundLong => '长任务';

  @override
  String get harmonyBackgroundStay => '把应用留在屏幕上';

  @override
  String get harmonyBackgroundUseRemote => '或者放到已连接的远程主机上跑';

  @override
  String get harmonyEngineBackgroundHint => '离开屏幕后本机引擎很快会暂停';

  @override
  String get harmonyPausedInBackground => '对话在后台可能暂停过';

  @override
  String get harmonyAlertsRequirement => '仅在应用运行时能发出提醒；切到后台很快会被系统挂起，期间无法提醒';

  @override
  String get harmonySchedulesLocal => '本机定时任务仅在应用运行时触发；应用挂起期间到点不会执行';

  @override
  String get harmonyPageUnavailable => '这个版本没有这个页面';

  @override
  String get harmonyNotificationSettingsFailed => '无法打开系统设置。请在「设置 → 通知和状态栏 → DSH Go」里开启通知。';

  @override
  String get harmonySearchUnavailable => '这个版本没有这项功能';

  @override
  String get harmonyCredentialsSection => '密钥';

  @override
  String get harmonyCredentialsUnreadable => '已保存的密钥无法读取';

  @override
  String get harmonyCredentialsClear => '清除已保存的密钥';

  @override
  String get harmonyCredentialsClearBody =>
      '重试无法恢复，必须清除重来。\n\n将删除本机保存的 API Key、DSH Remote 登录、SSH 密码/私钥和论坛登录（需重填重登）；已发分享链接仍在，但本机无法再删除。对话与主机列表保留。此操作不可撤销。';

  @override
  String get harmonyCredentialsClearAction => '清除密钥';

  @override
  String get harmonyCredentialsCleared => '已清除，请重新填写或登录';

  @override
  String get harmonyCredentialsClearFailed => '未能清除已保存的登录信息。请重试。';

  @override
  String get harmonyIconChangeFailed => '没能更换。使用自定义主题或应用分身时不能换桌面图标';

  @override
  String get harmonyEngineUnclean => '没有正常退出';

  @override
  String get harmonyFailureUnclean => '引擎没有正常退出';

  @override
  String get harmonyFailureUncleanHint => '可能是被系统回收、手动关闭，或引擎异常，具体原因不明。';

  @override
  String get harmonyFailureHeld => '已连续异常多次，引擎暂停自动启动。可手动重试，或换方式启动。';

  @override
  String get harmonyResetKept => '主机列表、App 设置和已保存密钥不受影响。确认后会重启 App 并在启动时完成重置。';

  @override
  String get harmonyResetReopening => '重置已记下，App 正在重新打开';

  @override
  String get harmonyResetCommittedTitle => '还差重新打开 App';

  @override
  String get harmonyResetCommittedBody => '重置已登记，将在下次打开 App 时完成。可立即重开，或稍后手动重开。';

  @override
  String get harmonyResetUnknownTitle => '不确定重置有没有记下';

  @override
  String get harmonyResetUnknownBody => '无法确认是否已登记重置。请重新打开 App 检查：已登记才会执行重置。';

  @override
  String get harmonyResetNotCommittedTitle => '没有重置';

  @override
  String get harmonyResetNotCommittedBody => '对话和文件都还在。引擎已经停了，重新打开 App 后恢复。';

  @override
  String get harmonyResetInstalling => '正在安装运行环境，装完再试';

  @override
  String get harmonyResetOlderPendingTitle => '已经有一次重置在等';

  @override
  String get harmonyResetOlderPendingBody => '这次的选择未生效。请重新打开 App，完成上一次登记的重置。';

  @override
  String get harmonyReopenApp => '重新打开';

  @override
  String get harmonyResetPendingTitle => '重置还没完成';

  @override
  String get harmonyResetPendingBody => '重新打开 App 继续。在这之前本机引擎不会启动。';

  @override
  String get harmonyResetFinishing => '正在完成重置';

  @override
  String get harmonyResetDone => '运行环境已重置';

  @override
  String get harmonyResetMaybeDone => 'App 已重开。若旧对话仍在，说明重置未生效，可再试一次。';

  @override
  String get harmonyUninstallHint => '删除已解压的运行环境和本机数据';

  @override
  String get harmonyUninstallBody => '将一并删除本机对话、工作区、插件、设置、界面配置与技能，随后重开 App。\n\n安装包自带的运行环境仍会保留，需卸载 App 才能释放。';

  @override
  String get harmonyUpdateNoticeTitle => '到发布页看获取方式';

  @override
  String get harmonyUpdateNoticeText => '鸿蒙版不能在应用内更新。发布页可能还没有鸿蒙安装包。';

  @override
  String get harmonyUpdateNoticeNoPage => '此版本未提供下载页面。请稍后再检查。';

  @override
  String get harmonyLiveTitle => '进度通知';

  @override
  String get harmonyLiveSwitch => '显示进度通知';

  @override
  String get harmonyLiveSubtitle => '对话进行中，在通知栏显示一条状态';

  @override
  String get harmonyLiveFooter => '这是普通通知，应用被系统挂起后不再更新。';

  @override
  String get harmonyLockScreenPrivacy => '锁屏显示内容由系统控制，见「设置 › 通知和状态栏 › 锁屏通知」';

  @override
  String get harmonyAlertsOffTitle => '提醒通知已关闭';

  @override
  String get harmonyAlertsOffText => '回复跑完和等你确认都不会提醒';

  @override
  String get harmonyEnableBanner => '横幅默认关闭，要弹出来请开启「横幅通知」';

  @override
  String get harmonyTerminalNoPty => '这个引擎没有交互终端，可连 SSH 主机';

  @override
  String get harmonyTerminalSupportedHosts => '在 SSH 主机上可用';

  @override
  String get harmonyPluginRemoveRefused => '这个引擎不能卸载插件';

  @override
  String get harmonyPluginRefusedHint => '可以开关随包插件，或连接电脑管理插件';

  @override
  String get harmonySetupStay => '安装时请留在这个页面';

  @override
  String get harmonyBackgroundSubtitleLong => '应用离开屏幕后，正在跑的对话会尽量继续';

  @override
  String get harmonyBackgroundLocalLong => '支持申请系统长时任务，让对话在后台继续跑（通知栏会有提示）。\n\n若被系统拒绝或收回，对话会暂停，切回 App 后尽量续跑';

  @override
  String get harmonyEngineBackgroundHintLong => '切到后台后，系统允许时会继续生成当前回复。';

  @override
  String get harmonyAlertsRequirementLong => '对话在后台继续跑时可正常提醒；一旦应用被系统挂起，期间将不再提醒';

  @override
  String get harmonySaveToFile => '保存到文件';

  @override
  String get harmonySaveChooseLocation => '选择保存位置';

  @override
  String get harmonySaving => '正在保存…';

  @override
  String get harmonySaved => '已保存';

  @override
  String get harmonyCommandExportDescription => '把这个对话的完整记录打包成 ZIP，分享或保存到文件';

  @override
  String get harmonySafeEnterTitle => '以安全模式启动？';

  @override
  String get harmonySafeEnterBody => '用安装包自带的配置启动，暂不加载自行安装的插件。不删除对话或原有配置。';

  @override
  String get harmonySafeReopenNote => '进行中的回复会中断，App 会重新打开。';

  @override
  String get harmonyRestoredReopening => '已恢复上次正常的配置，App 正在重新打开';

  @override
  String harmonySafeRepairPrompt(String what) {
    return '我的 DSH 正常模式出了问题（$what）。现在是安全模式，用的是随包的默认配置，我原来的配置没有动。请帮我找原因，动手改之前先告诉我要改什么。';
  }

  @override
  String get harmonyRemindersTitle => '闹钟和计时器';

  @override
  String get harmonyRemindersCanHint => '到点由系统直接提醒，不会唤醒引擎；若被系统拒绝，AI 会告知你';

  @override
  String get harmonyRemindersNoBuild => '这个版本没有开通系统提醒';

  @override
  String get harmonyRemindersNoDevice => '这台设备没有系统提醒';

  @override
  String get harmonyReminderSet => '已设提醒';

  @override
  String get harmonyReminderRefused => '系统未接受提醒，未设置（可能达上限或本版未开通）。';

  @override
  String get harmonyPluginVoiceUnavailable => '这台设备不能听你开口';

  @override
  String get harmonyKwSystemAccess => '权限一览,授权,通知权限,回复提醒,补开权限';

  @override
  String get harmonyKwBackground => '后台,保活,挂起,暂停,被杀,杀后台';

  @override
  String get harmonyKwEngineUninstall => '卸载,删除运行环境,清理本机数据';

  @override
  String get harmonyKwNotifyLive => '进度通知,通知栏进度,状态栏进度';

  @override
  String get harmonyKwAccent => '颜色,主题色,强调色';

  @override
  String get hubSessionDetails => '对话详情';

  @override
  String get hubTerminal => '终端';

  @override
  String get hubSessionNoTurns => '还没有完成的对话轮次';

  @override
  String get hubSessionElapsed => '用时';

  @override
  String get hubSessionSteps => '步骤';

  @override
  String get hubSessionChangedFiles => '修改过的文件';

  @override
  String get hubSessionTrajectoryHint => '每轮对话结束后，可在这里查看步骤和用时';

  @override
  String get hubSessionLoadEarlier => '加载更早的记录';

  @override
  String get hubSessionShowInChat => '在对话中查看';

  @override
  String get hubSessionShowSteps => '查看步骤';

  @override
  String get hubSessionError => '出错';

  @override
  String get hubSessionInterrupted => '已中断';

  @override
  String get hubSessionOutputLimit => '已达到输出上限';

  @override
  String get hubSessionNoChanges => '暂无文件改动';

  @override
  String get hubSessionShellChangesHint => '通过 Shell 命令修改的文件不在此列';

  @override
  String get hubSessionChanges => '文件改动';

  @override
  String get hubSessionChangesNote => '仅统计已加载记录中通过写入和编辑工具修改的文件';

  @override
  String get hubSessionNoGoal => '还没有目标或待办';

  @override
  String get hubSessionGoalHint => 'AI 列出待办后，可在这里查看进度';

  @override
  String get hubSessionGoal => '目标';

  @override
  String get hubSessionPlanMode => '计划模式';

  @override
  String get hubSessionPlanSwitching => '正在切换计划模式';

  @override
  String get hubSessionPlanHint => 'AI 只制定计划，不修改文件';

  @override
  String get hubSessionTodos => '待办';

  @override
  String get hubSessionNotStarted => '未开始';

  @override
  String get hubSessionTokenSpeed => 'tokens/秒';

  @override
  String get hubSessionTurnUsage => '每轮用量';

  @override
  String get hubSessionNoSubagents => '暂无子代理';

  @override
  String get hubSessionDelegations => '任务分配记录';

  @override
  String get hubTabTrajectory => '执行过程';

  @override
  String get hubTabChanges => '改动';

  @override
  String get hubTabFiles => '文件';

  @override
  String get hubTabProgress => '进度';

  @override
  String get hubTabContext => '上下文';

  @override
  String get hubTabSubagents => '子代理';

  @override
  String get hubTabJobs => '后台';

  @override
  String get hubSessionJobs => '后台任务';

  @override
  String get hubPlugins => '插件';

  @override
  String get hubSettingsFullAccessTitle => '开启完全权限？';

  @override
  String get hubSettingsFullAccessBody => 'AI 执行命令和修改文件前不再请求确认。请仅在信任任务内容时开启。';

  @override
  String get hubSettingsStorageTitle => '允许 AI 读写手机文件？';

  @override
  String get hubSettingsStorageAllow => '允许读写';

  @override
  String get hubSettingsStorageDenied => '请在系统设置中允许 DSH Go 访问所有文件，然后重试。';

  @override
  String get hubSettingsRestartRequired => '重启引擎后生效';

  @override
  String get hubSettingsRestartNow => '立即重启';

  @override
  String get hubSettingsInterface => '首页与交互';

  @override
  String get hubSettingsChat => '对话';

  @override
  String get hubSettingsPhoneFiles => '访问手机文件';

  @override
  String get hubSettingsPhoneFilesHint => '允许 AI 读取和修改手机中的文件';

  @override
  String get hubSettingsVisualReplies => '可视化回复';

  @override
  String get hubSettingsVisualRepliesHint => '在回复中显示图表、对比卡片和可选项';

  @override
  String get hubSettingsPreferences => '个人偏好';

  @override
  String get hubSettingsAppearance => '外观与语言';

  @override
  String get hubSettingsCollapseSteps => '回复完成后折叠步骤';

  @override
  String get hubSettingsWebPhoneLayoutHint => '按手机屏幕宽度排列网页内容';

  @override
  String get hubSettingsEngine => '本机引擎';

  @override
  String get hubSettingsProviders => '模型';

  @override
  String get hubSettingsShareConfig => '分享配置';

  @override
  String get hubSettingsAllFeatures => '全部功能';

  @override
  String get hubSettingsLicenses => '开源许可';

  @override
  String get hubSettingsAccount => 'DeepSeek 账号';

  @override
  String get hubSettingsSigningIn => '正在登录…';

  @override
  String get hubSettingsInvalidKey => 'API Key 无效，无法查询余额';

  @override
  String get hubSettingsNoApiKey => '未设置 API Key';

  @override
  String get hubSettingsApiKeyHint => '输入 API Key 后即可开始对话';

  @override
  String get hubSettingsSignInAccount => '登录 DeepSeek 账号';

  @override
  String get hubSettingsOrApiKey => '或填写 API Key';

  @override
  String get hubPluginShare => '分享插件';

  @override
  String get hubPluginDetails => '插件详情';

  @override
  String get hubPluginFeatured => '编辑推荐';

  @override
  String get hubPluginWebOnly => '仅网页版';

  @override
  String get hubPluginStars => '星标';

  @override
  String get hubPluginSource => '来源';

  @override
  String get hubPluginInstalledVersion => '已安装版本';

  @override
  String get hubPluginRequiresDsh => '需要 DSH';

  @override
  String get hubPluginPackageName => '包名';

  @override
  String get hubPluginHomepage => '主页';

  @override
  String get hubPluginRepository => '代码仓库';

  @override
  String get hubPluginManageTitle => '管理插件';

  @override
  String get hubPluginManage => '管理';

  @override
  String get hubPluginSafeModeInstall => '安全模式下无法安装插件';

  @override
  String get hubPluginInstallCommand => '获取安装命令';

  @override
  String get hubPluginInstallComputer => '在电脑上安装';

  @override
  String get hubPluginInstalling => '正在安装…';

  @override
  String get hubPluginAllowBuilds => '允许构建脚本并重试';

  @override
  String get hubPluginRetryInstall => '重试安装';

  @override
  String get hubPluginOfficial => 'DSH 官方';

  @override
  String get hubPluginNotLoaded => '加载失败';

  @override
  String get hubPluginComponents => '组件';

  @override
  String get hubPluginSafeModeRemove => '安全模式下无法卸载插件';

  @override
  String get hubPluginRemoveCommand => '获取卸载命令';

  @override
  String get hubPluginRemoveComputer => '在电脑上卸载';

  @override
  String get hubPluginUninstall => '卸载';

  @override
  String hubSessionTurns(int count) {
    return '共 $count 轮';
  }

  @override
  String hubSessionTurnsRunning(int count) {
    return '共 $count 轮，进行中';
  }

  @override
  String hubSessionStepCount(int count) {
    return '$count 步';
  }

  @override
  String hubSessionWaitTime(String duration) {
    return '等待用户 $duration';
  }

  @override
  String hubSessionTurn(int turn) {
    return '第 $turn 轮';
  }

  @override
  String hubSessionFileCount(int count) {
    return '改动了 $count 个文件';
  }

  @override
  String hubSessionEditCount(int count) {
    return '修改了 $count 次';
  }

  @override
  String hubSessionTurnOf(int turn, int total) {
    return '第 $turn / $total 轮';
  }

  @override
  String hubSessionCacheHit(String percent) {
    return '缓存命中率 $percent';
  }

  @override
  String get hubSessionBlocked => '受阻';

  @override
  String hubSessionBlockedReason(String reason) {
    return '受阻：$reason';
  }

  @override
  String hubSessionTodoSemantics(String content, String status) {
    return '$content，$status';
  }

  @override
  String get hubSettingsStorageBody => '开启后，AI 可读取和修改相册、下载目录和文档中的文件。引擎将重启一次。';

  @override
  String hubSettingsBalance(String amount) {
    return '余额 $amount';
  }

  @override
  String hubSettingsBalanceLow(String amount) {
    return '余额不足，剩余 $amount';
  }

  @override
  String hubSettingsAccountSemantics(String title, String subtitle) {
    return '账号：$title，$subtitle';
  }

  @override
  String hubSettingsHostSemantics(String name, String status) {
    return '远程主机：$name，$status';
  }

  @override
  String get hubSettingsApiKey => 'DeepSeek API Key';

  @override
  String hubPluginBrowserFailed(String address) {
    return '无法打开浏览器，请手动访问 $address';
  }

  @override
  String hubPluginYearMonth(int year, String month) {
    return '$year年$month月';
  }

  @override
  String hubPluginUpdateTo(String version) {
    return '更新到 $version';
  }

  @override
  String hubPluginInstallOn(String host) {
    return '安装到 $host';
  }

  @override
  String hubPluginComponentCount(int count) {
    return '$count 个';
  }

  @override
  String get hubPluginComponentSeparator => '、';

  @override
  String get hubSettingsAccountAndKey => '账号与 API Key';

  @override
  String get hubSettingsAiPermissions => 'AI 操作权限';

  @override
  String get hubSettingsSystemAccessHint => '查看和设置文件访问、无障碍、通知等权限';

  @override
  String get hubSettingsHelpHint => '在新对话中预填问题，确认后再发送';

  @override
  String get hubGroupAi => 'AI 与对话';

  @override
  String get hubGroupCapabilities => '工具与插件';

  @override
  String get hubGroupGeneral => '系统与隐私';

  @override
  String get hubGroupHosts => '引擎与性能';

  @override
  String get hubGroupHelp => '帮助与关于';

  @override
  String get hubPersonalization => '回复偏好与预设';

  @override
  String get hubPersonalizationAboutYou => '关于你';

  @override
  String get hubPersonalizationReplies => '回答';

  @override
  String get hubPersonalizationWorkStyle => '工作方式';

  @override
  String get hubPrivacy => '隐私与分享';

  @override
  String get hubPrivacySharing => '分享';

  @override
  String get hubInterfaceHome => '默认首页';

  @override
  String get hubInterfaceWebHint => '启动时打开 DSH 网页版';

  @override
  String get hubInterfaceOpenWeb => '打开网页版';

  @override
  String get hubInterfacePhoneLayout => '网页版适配手机屏幕';

  @override
  String get hubTableTint => '表格底色';

  @override
  String get hubTableTintFollow => '跟随主题';

  @override
  String get hubTableTintFill => '隔行着色';

  @override
  String get hubTableTintNone => '无底色';

  @override
  String get hubTableTintFillHint => '每隔一行显示浅色背景，方便阅读长表格';

  @override
  String get hubTableTintFollowHint => '表头使用浅色背景，其他行与正文一致';

  @override
  String get hubTableTintNoneHint => '只显示网格线';

  @override
  String get hubAbout => '关于 DSH Go';

  @override
  String get hubValueOff => '未开启';

  @override
  String get hubEngineStartup => '启动';

  @override
  String get hubThemeLightDark => '明暗';

  @override
  String get hubPermissionPhone => '手机';

  @override
  String get hubPermissionPhoneConfirm => '手机操控确认';

  @override
  String get hubHardwareEnterSends => '外接键盘按 Enter 发送';

  @override
  String get hubHardwareEnterSendsHint => '开启后，按 Shift+Enter 换行。屏幕键盘仍可换行，Ctrl/⌘+Enter 始终发送消息。';

  @override
  String get hubQuickPanel => '左滑快捷入口';

  @override
  String get hubQuickPanelSwipe => '左滑打开';

  @override
  String get hubQuickPanelSwipeHint => '在对话中向左滑动即可打开。代码块和表格仍可左右滚动。';

  @override
  String get hubQuickPanelItems => '快捷入口列表';

  @override
  String get hubQuickPanelItemsNone => '添加快捷入口后，左滑即可打开面板';

  @override
  String get iosSaveToFiles => '存到「文件」';

  @override
  String get iosFilesFolderHint => '文件 App 的 DSH Go 文件夹';

  @override
  String get iosSavingToFiles => '正在存到「文件」…';

  @override
  String get iosCommandExportDescription => '把这个对话的完整记录打包成 ZIP，分享或存到「文件」';

  @override
  String get iosEnableBanners => '横幅不弹时，到系统设置打开「横幅」';

  @override
  String get iosNotificationSettingsFailed => '无法打开系统设置。请在「设置 → DSH Go → 通知」里开启通知。';

  @override
  String get iosPluginsPermissionLocalThirdParty => '插件与 DSH 同权：可读写文件、执行命令、读 API Key，不受工作区沙箱限制。\n\n第三方提供，未经 DSH 官方审核。';

  @override
  String get iosPluginsPermissionLocalTrusted => '插件与 DSH 同权：可读写文件、执行命令、读 API Key，不受工作区沙箱限制。\n\n请只装你信任的插件。';

  @override
  String get iosIconChanged => '桌面图标已更换';

  @override
  String get iosPhotosDenied => '没有相册权限，未能保存';

  @override
  String get iosRelocationOriginUnavailable => '检测到旧对话，但原路径已找不到。数据完好，这些对话暂无法继续。';

  @override
  String get iosRelocationSessionIsolated => '部分对话迁移失败，已单独保留原文件与日志，可在「诊断」中导出反馈。';

  @override
  String get iosAccessSubtitle => '各项功能用到的系统权限';

  @override
  String get launchScreenTitle => '启动画面';

  @override
  String get launchDefault => '默认';

  @override
  String get launchCustom => '自定义';

  @override
  String get launchFit => '适配方式';

  @override
  String get launchFitFill => '填满';

  @override
  String get launchFitCenter => '居中';

  @override
  String get launchFrame => '调整位置';

  @override
  String get launchBackground => '背景色';

  @override
  String get launchBackdropAuto => '自动';

  @override
  String get launchBackdropEdge => '取自图片';

  @override
  String get launchBackdropWhite => '白色';

  @override
  String get launchBackdropBlack => '黑色';

  @override
  String get launchSound => '播放声音';

  @override
  String get launchSoundHint => '播放视频原声。手机处于静音或振动模式时不播放声音。';

  @override
  String get launchReplace => '更换图片或视频';

  @override
  String get launchPreview => '预览';

  @override
  String get launchFooter => '图片和动图最大 8 MB，视频最大 30 MB。应用冷启动时播放一次，轻点即可跳过。';

  @override
  String get launchChanged => '启动画面已更换';

  @override
  String launchChangedSize(String size) {
    return '启动画面已更换，$size';
  }

  @override
  String get launchTooLarge => '图片超过 8 MB';

  @override
  String get launchOverLimit => '文件超过 30 MB';

  @override
  String get launchUnsupported => '支持 PNG、JPEG、WebP、GIF 和 MP4';

  @override
  String get launchUnreadable => '无法读取文件，请重新选择';

  @override
  String get launchUnavailable => '无法打开相册';

  @override
  String get launchBroken => '无法读取';

  @override
  String get iconShortcutRow => '图片快捷方式';

  @override
  String get iconShortcutRowSubtitle => '用喜欢的图片创建桌面快捷方式';

  @override
  String get iconShortcutPick => '选择图片';

  @override
  String get iconShortcutChange => '换一张';

  @override
  String get iconShortcutHint => '拖动调整位置，双指缩放';

  @override
  String get iconShortcutName => '名称';

  @override
  String get iconShortcutAdd => '添加到桌面';

  @override
  String get iconShortcutNote => '创建快捷方式不会更换原应用图标。部分桌面会在快捷方式上显示角标。';

  @override
  String get iconShortcutAdded => '已添加到桌面';

  @override
  String get iconShortcutConfirm => '请在弹窗中确认添加';

  @override
  String get iconShortcutNoDialog => '如果没有弹窗，请在系统设置中允许 DSH Go 创建桌面快捷方式。';

  @override
  String get iconShortcutSettings => '去设置';

  @override
  String get iconShortcutUnsupported => '当前桌面不支持添加快捷方式';

  @override
  String get iconShortcutFailed => '添加失败，请稍后重试';

  @override
  String get searchKwLaunchScreen => '开屏,启动动画,闪屏,开机画面,欢迎画面,启动声音,开屏视频';

  @override
  String get searchKwIconShortcut => '快捷方式,自定义图标,桌面图片,换图标';

  @override
  String get liveSettingsTitle => '实时活动';

  @override
  String get liveSettingsSwitch => '显示实时活动';

  @override
  String get liveSettingsSubtitle => 'AI 执行任务、等待确认或操作手机时，在状态栏或锁屏上显示进度。';

  @override
  String get liveSettingsFooter => '使用 Android 16 的实时更新功能。显示位置和样式取决于手机型号和系统版本，部分设备可能只显示普通通知。';

  @override
  String get liveIosSubtitle => 'AI 执行任务或等待确认时，在灵动岛和锁屏上显示进度和用时。';

  @override
  String get liveIosFooter => '需要 iOS 16.2 或更高版本，锁屏时隐藏标题。iOS 17 或更高版本可在卡片中停止本轮对话。应用被系统挂起时，卡片会显示「暂停更新」。';

  @override
  String get localeTitle => '语言';

  @override
  String get localeSystem => '跟随系统';

  @override
  String get localeZh => '简体中文';

  @override
  String get localeEn => 'English';

  @override
  String localEnvLowStorage(int needed) {
    return '存储空间不足，需要约 $needed MB';
  }

  @override
  String get localEnvUnavailable => '这台设备暂时不能在本机运行 DSH';

  @override
  String get localEnvUnsupported => '暂不支持';

  @override
  String get localEnvRecommended => '推荐';

  @override
  String get localEnvInstallTitle => '安装本机运行环境';

  @override
  String get localEnvInstallMessage => '在这台手机上运行 DSH';

  @override
  String localEnvFactStorage(int storage) {
    return '约 $storage MB 存储空间';
  }

  @override
  String localEnvFactMemory(int memory) {
    return '运行时约 $memory MB 内存';
  }

  @override
  String get localEnvNotInstalled => '本机未安装运行环境';

  @override
  String get localEnvUninstall => '卸载运行环境';

  @override
  String get localEnvUninstallHint => '释放存储空间';

  @override
  String get localEnvUninstallTitle => '卸载运行环境？';

  @override
  String get localEnvUninstallBody => '本机的对话、工作区、插件、设置、界面配置和技能会一并删除。';

  @override
  String get localEnvUninstallConfirm => '卸载';

  @override
  String get localEnvUninstallFailed => '未能卸载本机运行环境。请重试。';

  @override
  String get localEnvPhoneNeedsRuntime => '安装本机运行环境后可用';

  @override
  String get localEnvSignInNeedsRuntime => '需要本机运行环境';

  @override
  String get localEnvSignInInstallFirst => '安装后即可登录';

  @override
  String get engineStartReopensApp => '引擎每次打开 App 只能启动一次，再启动会重新打开 App。';

  @override
  String get engineReopenFailed => '请退出并重新打开 DSH Go，再启动本机引擎。';

  @override
  String get engineCapShell => '命令行';

  @override
  String engineCapShellBuiltin(int count) {
    return '内置 $count 个命令';
  }

  @override
  String get engineCapShellSystem => '系统';

  @override
  String get engineCapNodeScripts => 'Node 脚本';

  @override
  String get engineCapMarket => '安装市场插件';

  @override
  String get engineCapBackground => '切到后台时';

  @override
  String get engineCapMayFreeze => '可能被系统暂停';

  @override
  String get engineCapKeepsRunning => '继续运行';

  @override
  String get engineCapYes => '可以';

  @override
  String get engineCapNone => '不可用';

  @override
  String get marketInstallRefused => '这个引擎不能安装市场插件';

  @override
  String get marketDisclaimerTitle => '安装第三方插件前';

  @override
  String get marketDisclaimerBody =>
      '第三方插件可能联网、加载外部内容，或在权限范围内读取、修改和发送数据。安装或更新前，请核对来源、开发者、权限和隐私说明。请勿向不可信的插件提供密码或 API 密钥，也不要通过不明链接登录或付款。\n\n插件由各自的开发者提交和维护。收录或通过自动检查不代表 DSH Go 推荐，也不保证安全、隐私或兼容性。插件中的外部链接、推广和付费服务不属于 DSH Go 官方服务。\n\n如有异常，请停用插件，并通过项目反馈渠道提供插件名称、版本和问题描述。请勿提交密钥或未脱敏的日志。第三方开发者依法对其插件和服务负责。本说明不限制你的合法权利，也不免除 DSH Go 应承担的法定责任。';

  @override
  String get marketDisclaimerLeave => '暂不进入';

  @override
  String get marketDisclaimerAccept => '我已阅读，进入市场';

  @override
  String get marketSectionOfficial => '官方';

  @override
  String get marketSectionAdapted => '适配 DSH Go';

  @override
  String get marketSectionAll => '全部';

  @override
  String get marketSectionFailed => '无法加载官方目录';

  @override
  String get marketTierOfficial => '官方';

  @override
  String get marketTierAdapted => '适配 DSH Go';

  @override
  String get marketRiskMedium => '中风险';

  @override
  String get marketRiskHigh => '高风险';

  @override
  String get marketFlagInstallScripts => '安装时运行脚本';

  @override
  String get marketFlagInstallScriptsBody => '插件包包含安装脚本（preinstall、install 或 postinstall），安装时可能自动执行。';

  @override
  String get marketFlagNativeCode => '含原生代码';

  @override
  String get marketFlagNativeCodeBody => '检测到 .node、binding.gyp 或二进制文件。插件可能包含无法直接查看源码的原生程序。';

  @override
  String get marketFlagShell => '执行命令';

  @override
  String get marketFlagShellBody => '插件可能通过 child_process 执行系统命令。';

  @override
  String get marketFlagNetwork => '联网';

  @override
  String get marketFlagNetworkBody => '插件可能通过 fetch、HTTP 或 WebSocket 发送网络请求。';

  @override
  String get marketFlagFilesystem => '写入工作区外的文件';

  @override
  String get marketFlagFilesystemBody => '插件可能修改工作区以外的文件。';

  @override
  String get marketFlagObfuscated => '代码难以审阅';

  @override
  String get marketFlagObfuscatedBody => '部分大文件经过压缩或混淆，难以核实其行为。';

  @override
  String get marketFlagNotAdapted => '未适配 DSH Go';

  @override
  String get marketFlagNotAdaptedBody => '插件未声明 DSH Go 原生界面，无法在应用中显示原生控件。';

  @override
  String get marketFlagOtherBody => '自动检查发现的其他特征';

  @override
  String get marketChecksTitle => '自动检查';

  @override
  String get marketChecksClean => '自动检查未发现风险特征，不代表插件绝对安全。';

  @override
  String get marketChecksNote => '以下特征由自动检查识别，不一定表示插件有恶意。';

  @override
  String marketCheckedOn(String date) {
    return '检查时间：$date';
  }

  @override
  String marketScreenshot(int index) {
    return '截图 $index';
  }

  @override
  String marketRiskConfirmTitle(String name) {
    return '仍要安装「$name」？';
  }

  @override
  String get marketRiskConfirmAction => '继续安装';

  @override
  String get marketPinnedVersion => '锁定版本';

  @override
  String get marketRequiresApp => '需要 DSH Go';

  @override
  String marketNeedsApp(String version) {
    return '需要 DSH Go $version 或更高版本';
  }

  @override
  String get marketUpdateAvailable => '有更新';

  @override
  String get marketBlockedTitle => '此版本已下架';

  @override
  String marketBlockedMessage(String version) {
    return '已安装的 $version 已从插件市场下架，建议卸载该版本。';
  }

  @override
  String get marketBlockedRow => '此版本已下架，建议卸载';

  @override
  String get marketBlockedBadge => '已下架';

  @override
  String get marketVerifying => '正在核对版本…';

  @override
  String get marketMismatchTitle => '插件包校验失败';

  @override
  String marketMismatchMessage(String version) {
    return 'npm 上的 $version 与插件市场检查的安装包不一致，已停止安装。';
  }

  @override
  String get marketSubmit => '提交插件';

  @override
  String get marketSubmitHint => '在 GitHub 提交插件以供检查';

  @override
  String marketLinkNotFound(String name) {
    return '插件市场中未找到 $name';
  }

  @override
  String get marketVerificationUnavailableTitle => '暂时无法核对版本';

  @override
  String get marketVerificationUnavailableBody => '无法获取 npm 校验信息，尚未开始安装。请检查网络后重试。';

  @override
  String marketCombinedCount(int count) {
    return '$count 个插件';
  }

  @override
  String get marketViewOfficial => 'DSH Go 市场';

  @override
  String get marketViewCommunity => '社区目录';

  @override
  String get marketAllCategories => '全部分类';

  @override
  String get marketResetFilters => '重置筛选';

  @override
  String get marketNoFilteredPlugins => '没有符合筛选条件的插件';

  @override
  String get marketSourcePro => 'DSH Market Pro';

  @override
  String get marketSourceDshfind => 'dshfind';

  @override
  String get marketSwitchSource => '切换插件来源';

  @override
  String get marketSourceNotePro => '此社区目录由 Bruce Van 按 MIT 协议维护，不属于 DSH Go 官方服务。收录插件不代表通过安全审查。';

  @override
  String get marketSourceNoteDshfind => '此社区目录由 dshfind 提供，不属于 DSH Go 官方服务。收录插件不代表通过安全审查。';

  @override
  String get marketOfficialEmpty => '官方目录暂无插件';

  @override
  String get marketTagsTitle => '标签';

  @override
  String get marketFeaturesTitle => '支持的功能';

  @override
  String get marketFeatureNativeSlots => '原生入口';

  @override
  String get marketFeatureNativeCards => '原生卡片';

  @override
  String get marketFeatureMedia => '媒体生成';

  @override
  String get marketFeatureSettingsPage => '原生设置页';

  @override
  String get marketGitBadge => 'Git';

  @override
  String get marketGitInstallNote => '此插件来自 Git 仓库，安装时需要连接 GitHub。';

  @override
  String get marketSortLabel => '排序';

  @override
  String get marketSortDefault => '默认';

  @override
  String get marketSortTrending => '热门';

  @override
  String get marketSortDownloads => '安装量最高';

  @override
  String get marketSortLikes => '获赞最多';

  @override
  String get marketSortNewest => '最新';

  @override
  String get marketStatsDownloads => '安装';

  @override
  String get marketLikeAction => '赞';

  @override
  String get marketLikedAction => '已赞';

  @override
  String get marketLikeRateLimited => '操作太频繁，请稍后再试';

  @override
  String get marketLikeFailed => '未能保存，请稍后再试';

  @override
  String get marketReactionsTitle => '用户评价';

  @override
  String get marketReactionsHint => '最多选 2 项';

  @override
  String get marketReactionsLimitNotice => '最多选择 2 个评价标签';

  @override
  String get marketReactionStable => '稳定省心';

  @override
  String get marketReactionAdapted => '适配极佳';

  @override
  String get marketReactionUseful => '实用高效';

  @override
  String get marketReactionCute => '颜值在线';

  @override
  String get marketReactionPolished => '细节精致';

  @override
  String get marketReactionFun => '好玩有趣';

  @override
  String get mcpAddTitle => '添加 MCP 服务器';

  @override
  String get mcpImport => '从 Codex 或 Claude Code 导入';

  @override
  String get mcpOff => '已关闭';

  @override
  String get mcpUnrecognized => '无法识别此配置，请在主机上修改。';

  @override
  String get mcpNotEditable => '请在提供此服务器的连接器中修改设置。';

  @override
  String get mcpEnableFailed => '无法打开连接器插件';

  @override
  String get mcpUnsupported => '当前主机上的 DSH 不支持在此管理 MCP 服务器。';

  @override
  String get mcpChangedElsewhere => '此服务器的设置已在其他位置更改。请重新打开页面后再编辑。';

  @override
  String get mcpConflict => '服务器列表已更新，请重试。';

  @override
  String get mcpSignIn => '登录';

  @override
  String get mcpNameHint => '最多 32 个字符，仅限字母、数字、短横线和下划线';

  @override
  String get mcpNameFixed => '保存后无法更改名称';

  @override
  String get mcpNameRequired => '请填写名称';

  @override
  String get mcpTransport => '连接方式';

  @override
  String get mcpTransportHttp => '远程地址';

  @override
  String get mcpTransportStdio => '本地命令';

  @override
  String get mcpCommandHelp => '命令将以你的权限在主机上运行，不受沙箱限制。请只填写可信命令。';

  @override
  String get mcpUrl => '地址';

  @override
  String get mcpUrlRequired => '请填写服务器地址';

  @override
  String get mcpHeaders => '请求头';

  @override
  String get mcpHeaderAdd => '添加请求头';

  @override
  String get mcpCommand => '命令';

  @override
  String get mcpCommandRequired => '请填写命令';

  @override
  String mcpArg(int index) {
    return '参数 $index';
  }

  @override
  String get mcpArgAdd => '添加参数';

  @override
  String get mcpEnv => '环境变量';

  @override
  String get mcpEnvAdd => '添加环境变量';

  @override
  String get mcpCwd => '工作目录';

  @override
  String get mcpCwdHint => '留空时使用主机的默认目录';

  @override
  String get mcpRowValue => '值';

  @override
  String get mcpRowSecret => '密钥';

  @override
  String get mcpRowSecretHelp => '密钥保存在主机的凭据库中，配置文件只记录引用。';

  @override
  String get mcpSecretKept => '已保存。留空则保留原值';

  @override
  String get mcpAuth => '认证';

  @override
  String get mcpAuthNone => '无';

  @override
  String get mcpAuthToken => '令牌';

  @override
  String get mcpToken => 'Bearer 令牌';

  @override
  String get mcpTokenRequired => '请填写令牌';

  @override
  String get mcpClientId => 'Client ID（可选）';

  @override
  String get mcpScope => 'Scope（可选）';

  @override
  String get mcpOAuthHelp => '保存并启用服务器后，可在此页登录。';

  @override
  String get mcpInheritedNote => '此服务器由插件添加，可修改或关闭，无法删除。';

  @override
  String get mcpDelete => '删除服务器';

  @override
  String mcpDeleteTitle(String name) {
    return '删除「$name」？';
  }

  @override
  String get mcpDeleteBody => '同时删除此服务器保存的密钥和 OAuth 授权。';

  @override
  String get mcpProblemNameInvalid => '名称最多 32 个字符，仅限字母、数字、短横线和下划线。';

  @override
  String get mcpProblemNameTaken => '已有同名服务器。名称不区分大小写，短横线和下划线也视为相同。';

  @override
  String get mcpProblemUrlInvalid => '地址必须以 http:// 或 https:// 开头';

  @override
  String get mcpProblemRowKeyMissing => '请为每一行填写名称';

  @override
  String get mcpProblemRowKeyReserved => '名称不能是 __jsExpr';

  @override
  String get mcpProblemRowKeyDuplicate => '名称重复。名称不区分大小写，短横线和下划线也视为相同。';

  @override
  String get mcpProblemRowSecretMissing => '请为标记为密钥的项目填写值';

  @override
  String get mcpProblemAuthorizationHeader => '使用令牌或 OAuth 时，请移除手动添加的 Authorization 请求头。';

  @override
  String get mcpProblemNameOAuth => '使用 OAuth 时，名称必须以小写字母开头，且只能包含小写字母、数字和短横线。';

  @override
  String get mcpImportTitle => '导入 MCP 服务器';

  @override
  String get mcpImportNote => '仅导入名称和地址或命令。请在导入后单独设置请求头、令牌、OAuth 和环境变量。';

  @override
  String mcpImportMissing(String path) {
    return '找不到文件：$path';
  }

  @override
  String mcpImportUnreadable(String path) {
    return '无法读取文件：$path';
  }

  @override
  String get mcpImportEmpty => '文件中没有 MCP 服务器配置';

  @override
  String mcpImportAction(int count) {
    return '导入 $count 个';
  }

  @override
  String mcpImportDone(int count) {
    return '已导入 $count 个服务器';
  }

  @override
  String get mcpImportDisabled => '原配置中已禁用';

  @override
  String mcpImportProject(String project) {
    return '仅用于项目 $project';
  }

  @override
  String get mcpImportImported => '已导入';

  @override
  String get mcpImportSkipped => '读取后配置已变更，未导入';

  @override
  String mcpImportFailedItem(String message) {
    return '导入失败：$message';
  }

  @override
  String get mcpBlockedAppEntry => '此服务器由 Codex 应用提供，只能在 Codex 中运行。';

  @override
  String get mcpBlockedTemplate => '包含 DSH 不支持的 \${…} 表达式';

  @override
  String get mcpBlockedDirectory => '所属项目的文件夹已不存在';

  @override
  String mcpBlockedTransport(String detail) {
    return '不支持连接方式：$detail';
  }

  @override
  String mcpBlockedEnvironment(String detail) {
    return '此服务器运行在 Codex 环境 $detail 中，无法在当前主机上运行。';
  }

  @override
  String mcpBlockedEntry(String detail) {
    return '配置项 $detail 缺失或无效';
  }

  @override
  String mcpBlockedNameTaken(String detail) {
    return '与已有服务器「$detail」重名';
  }

  @override
  String get mcpBlockedDraft => 'DSH 不支持此配置：';

  @override
  String get connectorsOfficial => '官方连接器';

  @override
  String get connectorFeishu => '飞书';

  @override
  String get connectorWecom => '企业微信';

  @override
  String get connectorDingtalk => '钉钉';

  @override
  String get connectorTencentMeeting => '腾讯会议';

  @override
  String get connectorTencentDocs => '腾讯文档';

  @override
  String get connectorFeishuHint => '在对话中使用飞书文档、消息及其他已授权的功能';

  @override
  String get connectorWecomHint => '在对话中使用企业微信的文档、日程、会议、待办和消息';

  @override
  String get connectorDingtalkHint => '在对话中使用钉钉的日程、待办、文档、AI 表格、群聊和通讯录';

  @override
  String get connectorTencentMeetingHint => '在对话中使用腾讯会议的会议、录制、纪要和会议报告';

  @override
  String get connectorNotionHint => '在对话中使用 Notion 页面、数据库及其他已授权的内容';

  @override
  String get connectorTencentDocsHint => '在对话中使用已授权的腾讯文档';

  @override
  String get connectorLinearHint => '在对话中使用 Linear 的问题、项目和评论';

  @override
  String connectorStillRemoving(String title) {
    return '正在卸载「$title」，请等待卸载完成后再安装。';
  }

  @override
  String get mcpHostAdd => '添加到主机设置';

  @override
  String get mcpHostAddHint => '可设置工具加载方式、超时时间和断线重连';

  @override
  String get mcpHostHint => '服务器配置将写入主机设置，修改后立即生效。';

  @override
  String get mcpHostPlainValues => '请求头和环境变量会以明文保存在主机设置中，不会存入密钥库。要使用令牌，请改用「添加 MCP 服务器」。';

  @override
  String get mcpHeaderLines => '每行填写一项，格式为「名称: 值」';

  @override
  String get mcpArgs => '参数';

  @override
  String get mcpArgLines => '每行一个参数';

  @override
  String get mcpEnvLines => '每行填写一项，格式为「名称=值」';

  @override
  String get mcpToolLoading => '加载工具';

  @override
  String get mcpToolLoadingEager => '启动时全部加载';

  @override
  String get mcpToolLoadingOnDemand => '按需加载';

  @override
  String get mcpToolLoadingHint => '工具较多时建议选择「按需加载」。模型先读取工具目录，使用时再加载具体工具。';

  @override
  String get mcpTimeouts => '超时（秒）';

  @override
  String get mcpDefaultsHint => '留空则使用输入框中显示的默认值。';

  @override
  String get mcpTimeoutToolCall => '每次工具调用';

  @override
  String get mcpTimeoutStartup => '启动';

  @override
  String get mcpTimeoutClose => '关闭';

  @override
  String get mcpReconnect => '断线重连';

  @override
  String get mcpReconnectOn => '断线后自动重连';

  @override
  String get mcpReconnectAttempts => '最大重试次数';

  @override
  String get mcpReconnectFirst => '首次等待时间（秒）';

  @override
  String get mcpReconnectLongest => '最长等待时间（秒）';

  @override
  String get mcpUseOAuth => '用 OAuth 登录';

  @override
  String get mcpHostOAuthHelp => '此处仅设置 OAuth 选项。如需在应用内登录，请通过「添加 MCP 服务器」添加。';

  @override
  String get mcpOAuthRequestTimeout => '请求超时（秒）';

  @override
  String get mcpOAuthWait => '等待授权（秒）';

  @override
  String get mcpOpenAuthorization => '打开授权页';

  @override
  String get mcpHostInherited => '此服务器来自主机默认配置，可修改或关闭，无法删除。';

  @override
  String get mcpHostDeleteBody => '仅从主机设置中移除此服务器，不会删除已保存的 OAuth 授权。';

  @override
  String get mcpWholeNumber => '重试次数必须是正整数';

  @override
  String get mcpPositiveSeconds => '请输入大于 0 的秒数';

  @override
  String get mcpSecondsTooLong => '超出时间上限，最长约 24 天';

  @override
  String get mcpAdvanced => '高级';

  @override
  String get mcpAdvancedHint => '工具加载、超时和断线重连';

  @override
  String get mcpAdvancedUnavailable => '服务器未运行或主机不支持，暂时无法修改这些设置。';

  @override
  String get mcpAdvancedReadOnly => '此主机的设置在应用内只读，请在主机上修改。';

  @override
  String get mcpReconnectOrder => '首次等待时间不能超过最长等待时间';

  @override
  String get mediaGenerateTile => '生成';

  @override
  String get mediaAiGenerated => 'AI 生成';

  @override
  String mediaCostEstimate(String amount) {
    return '约 $amount';
  }

  @override
  String mediaSavedCount(int count) {
    return '已将 $count 张图片保存到相册';
  }

  @override
  String get mediaRegenerate => '重新生成';

  @override
  String get mediaCopyPrompt => '复制提示词';

  @override
  String get mediaFileGone => '文件已不存在';

  @override
  String get mediaKindImage => '图像';

  @override
  String get mediaKindVideo => '视频';

  @override
  String get mediaTitleImage => '生成图像';

  @override
  String get mediaTitleVideo => '生成视频';

  @override
  String get mediaOpenElsewhere => '在其他应用中打开';

  @override
  String get mediaShowInFiles => '在文件中显示';

  @override
  String get mediaGenerating => '生成中';

  @override
  String get mediaCancelled => '已取消';

  @override
  String get mediaNotGenerated => '未生成';

  @override
  String mediaPartial(int done, int total) {
    return '$done / $total 张';
  }

  @override
  String mediaCount(int count) {
    return '$count 张';
  }

  @override
  String mediaSeconds(int seconds) {
    return '$seconds 秒';
  }

  @override
  String mediaImageOf(int index, int count) {
    return '第 $index 张，共 $count 张';
  }

  @override
  String mediaPageOf(int index, int count) {
    return '$index / $count';
  }

  @override
  String get mediaErrorPolicyInput => '描述未通过内容审核';

  @override
  String get mediaErrorPolicyOutput => '生成结果未通过内容审核';

  @override
  String get mediaErrorAuth => '尚未获得服务授权';

  @override
  String get mediaErrorBalance => '余额不足';

  @override
  String get mediaErrorQuota => '今天的额度已用完';

  @override
  String get mediaErrorUnavailable => '服务暂时不可用';

  @override
  String get mediaErrorExpired => '结果已过期';

  @override
  String get mediaErrorGeneric => '生成失败';

  @override
  String get mediaVary => '变体';

  @override
  String get mediaEdit => '编辑';

  @override
  String get mediaRevise => '修改';

  @override
  String get mediaMakeVideo => '做成视频';

  @override
  String get mediaDetailModel => '模型';

  @override
  String get mediaDetailSize => '尺寸';

  @override
  String get mediaDetailCost => '费用';

  @override
  String get mediaDetailProvenance => '来源标识';

  @override
  String get mediaDetailFile => '文件';

  @override
  String mediaOriginalPrompt(String text) {
    return '原文：$text';
  }

  @override
  String get mediaProvenanceC2pa => 'C2PA';

  @override
  String get mediaProvenanceImplicit => '隐式';

  @override
  String get mediaProvenanceVisible => '可见水印';

  @override
  String get mediaModeExit => '退出生成';

  @override
  String mediaModeLabel(String summary) {
    return '生成参数：$summary';
  }

  @override
  String get mediaParamModel => '模型';

  @override
  String get mediaParamAspect => '比例';

  @override
  String get mediaParamCount => '数量';

  @override
  String get mediaParamQuality => '清晰度';

  @override
  String get mediaParamDuration => '时长';

  @override
  String get mediaQualityAuto => '自动';

  @override
  String get mediaQualityStandard => '标准';

  @override
  String get mediaQualityHigh => '高清';

  @override
  String get mediaQuality4k => '4K';

  @override
  String get mediaQualityLevelLow => '低';

  @override
  String get mediaQualityLevelMedium => '中';

  @override
  String get mediaQualityLevelHigh => '高';

  @override
  String get mediaModelPick => '请选择';

  @override
  String get mediaPickModelFirst => '请先选择模型';

  @override
  String mediaPricePerImage(String price) {
    return '$price / 张';
  }

  @override
  String mediaPricePerSecond(String price) {
    return '$price / 秒';
  }

  @override
  String get mediaManageModels => '管理';

  @override
  String get mediaHintImage => '描述你想要的画面…';

  @override
  String get mediaHintVideo => '描述画面和镜头…';

  @override
  String get mediaHintEdit => '描述想要修改的内容…';

  @override
  String get mediaFirstFrame => '首帧';

  @override
  String get mediaLastFrame => '尾帧';

  @override
  String get mediaNoLastFrame => '当前模型不支持指定尾帧';

  @override
  String get mediaNoRefs => '当前模型不支持参考图';

  @override
  String mediaRefLimit(int count) {
    return '最多可添加 $count 张参考图';
  }

  @override
  String get mediaNoDescription => '请先描述想要的画面';

  @override
  String get mediaDescriptionTooLong => '描述过长，请精简后重试';

  @override
  String get mediaInstallTitle => '图像与视频';

  @override
  String get mediaInstallBody => '当前主机尚未安装图像与视频插件';

  @override
  String get mediaInstallAction => '在此主机上安装';

  @override
  String get mediaUnavailableTitle => '生成模式不可用';

  @override
  String get mediaUnavailableBody => '当前主机上的图像与视频插件版本不兼容。你仍可在对话中描述想生成的画面。';

  @override
  String get mediaUnavailableAction => '管理插件';

  @override
  String get mediaSettingsTitle => '图像与视频';

  @override
  String get searchKwMediaGeneration => '生图,画图,文生图,视频生成,AI 绘画,生成图片,生成视频';

  @override
  String get mediaSettingsDefaults => '默认';

  @override
  String get mediaSettingsLegacyDefault => '旧版默认模型';

  @override
  String get mediaSettingsLegacyDefaultHint => '沿用 0.2.x 版设置。未单独指定图像或视频模型时使用。';

  @override
  String get mediaSettingsLegacyDefaultStale => '对应服务已不可用。请清除此设置，避免生成失败。';

  @override
  String get mediaSettingsLegacyDefaultClear => '清除旧版默认模型';

  @override
  String get mediaSettingsDefaultModel => '默认模型';

  @override
  String get mediaSettingsDefaultFooterLegacy => '旧版插件只能设置一个默认模型。更新插件后，可分别为图像和视频选择模型。';

  @override
  String get mediaSettingsDefaultsFooter => '可分别设置图像和视频的默认模型。留空时使用第一个可用模型。';

  @override
  String get mediaSettingsNoVideoModels => '当前主机暂无视频模型';

  @override
  String get mediaSettingsServices => '服务';

  @override
  String get mediaSettingsAddService => '添加服务';

  @override
  String get mediaSettingsAddServiceHint => '选择服务商预设后，将自动填写地址、协议和模型。';

  @override
  String mediaSettingsServiceLimit(int count) {
    return '最多 $count 个服务';
  }

  @override
  String get mediaSettingsNoServices => '请先添加服务商，再生成图像或视频。';

  @override
  String get mediaSettingsNoModels => '未选择模型';

  @override
  String get mediaSettingsKeyMissing => '未配置 API Key';

  @override
  String get mediaSettingsCatalogMissing => '插件未提供模型目录。你可以编辑已有服务，但暂时无法添加服务或选择默认模型。';

  @override
  String get mediaSettingsCatalogBroken => '无法读取模型目录，请检查插件版本。你可以编辑已有服务，但暂时无法添加服务或选择默认模型。';

  @override
  String get mediaSettingsCatalogEmpty => '模型目录为空。你可以编辑已有服务，但暂时无法添加服务或选择默认模型。';

  @override
  String get mediaSettingsNoPresets => '暂无可添加的服务。';

  @override
  String get mediaSettingsLimits => '请求上限';

  @override
  String get mediaSettingsLimitsHint => '设置每次请求的图片数量和大小上限。默认使用插件允许的最大值。';

  @override
  String get mediaSettingsMaxImages => '每次请求的图片数量上限';

  @override
  String get mediaSettingsMaxImageBytes => '单张原图大小上限（字节）';

  @override
  String get mediaSettingsMaxResponseBytes => '服务响应大小上限（字节）';

  @override
  String get mediaSettingsMaxTotalImageBytes => '单次请求的图片总大小上限（字节）';

  @override
  String get mediaSettingsMaxVideoBytes => '原始视频大小上限（字节）';

  @override
  String get mediaSettingsBudget => '费用保护';

  @override
  String get mediaSettingsDailyBudget => '每日预算（元）';

  @override
  String get mediaSettingsDailyBudgetHint => '按北京时间每日重置。预算用完后将暂停生成。';

  @override
  String get mediaSettingsUnknownPriceHold => '价格未知时每次预留（元）';

  @override
  String get mediaSettingsUnknownPriceHoldHint => '预留金额仅用于逐次确认，不限制服务商的实际收费。';

  @override
  String get mediaSettingsApiKey => 'API Key';

  @override
  String get mediaSettingsReuseKey => '共用密钥';

  @override
  String get mediaSettingsReuseKeyHint => '同一服务商的图像和视频服务可共用一个 API Key，无需重复填写。';

  @override
  String get mediaSettingsReuseKeyNone => '该服务商暂无其他服务。';

  @override
  String get mediaSettingsReuseKeyShared => '已共用';

  @override
  String get mediaSettingsModels => '模型';

  @override
  String get mediaSettingsModelsEmpty => '目录中没有支持此协议的模型';

  @override
  String get mediaSettingsModelKeepOne => '至少保留一个模型';

  @override
  String get mediaSettingsModelMissing => '目录中不存在';

  @override
  String get mediaSettingsAdvanced => '高级';

  @override
  String get mediaSettingsBaseUrl => 'API 根地址';

  @override
  String get mediaSettingsProvider => '服务商标识';

  @override
  String get mediaSettingsKeyRef => '凭据名';

  @override
  String get mediaSettingsKeyRefInvalid => '凭据名只能包含字母、数字和下划线';

  @override
  String get mediaSettingsResponseFormat => '返回格式';

  @override
  String get mediaSettingsResponseFormatAuto => '按协议';

  @override
  String get mediaSettingsServiceId => '服务 ID';

  @override
  String get mediaSettingsServiceGone => '此服务已不存在';

  @override
  String get mediaSettingsServiceGoneBody => '服务可能已在其他位置删除。可返回上一页重新添加。';

  @override
  String get mediaSettingsDelete => '删除服务';

  @override
  String mediaSettingsDeleteTitle(String name) {
    return '删除「$name」？';
  }

  @override
  String get mediaSettingsDeleteBody => '仅从当前主机移除此服务，并清除关联的默认模型设置。API Key 会保留。';

  @override
  String get mediaSettingsNoImageModels => '目录中暂无图像模型';

  @override
  String get mediaSettingsNoAvailableService => '暂无可用服务，请先添加服务并填写 API Key。';

  @override
  String get mediaSettingsNoImageService => '暂无可用的图像服务，请先添加服务并填写 API Key。';

  @override
  String get mediaSettingsNoVideoService => '暂无可用的视频服务，请先添加服务并填写 API Key。';

  @override
  String get mediaSettingsKeyExternal => '此处仅引用该值，请在原设置中修改';

  @override
  String get mediaSettingsEnabledHint => '关闭后将不再使用此服务生成内容';

  @override
  String get mediaConfigKeySaved => '已保存，未验证';

  @override
  String get mediaConfigKeyUnknown => '状态未知';

  @override
  String get mediaConfigKeyNote => '保存密钥不会验证身份或模型权限。密钥状态以主机记录为准。';

  @override
  String mediaConfigConsumers(String services) {
    return '共用此密钥的服务：$services。修改或删除密钥会影响这些服务，主机上的其他功能也可能受到影响。';
  }

  @override
  String get mediaConfigCheck => '检查已保存的配置';

  @override
  String get mediaConfigCheckNote => '仅在本地检查配置，不联网、不收费。\n\n此检查不会验证密钥、网络连接、账户余额、模型权限或地区限制。实际可用性以主机为准。';

  @override
  String get mediaConfigCheckReady => '未发现本地配置问题';

  @override
  String get mediaConfigCheckMissingKey => '主机尚未确认密钥已保存。';

  @override
  String get mediaConfigCheckModels => '请检查是否已选择模型、模型是否在目录中，以及协议是否匹配。';

  @override
  String get mediaConfigCheckDisabled => '此服务已关闭。';

  @override
  String get mediaConfigUrlInvalid => '请输入包含主机名的 HTTPS 地址，不要包含凭据、参数、# 片段或空格。';

  @override
  String get mediaConfigUrlEndpoint => '请仅填写 API 根地址。主机会自动补全请求路径。';

  @override
  String get mediaConfigUrlRoot => '此协议只需填写 https://主机名，不要添加 API 路径。';

  @override
  String get mediaConfigUrlHint => '请填写 API 根地址，不要填写完整请求路径。使用 OpenAI 兼容服务时请保留 /v1 等前缀。';

  @override
  String get mediaConfigPreview => '生成请求预览';

  @override
  String get mediaConfigPreviewNote => '预览仅显示创建或生成请求的路径，不会测试连接或提交请求。编辑和查询状态可能使用其他路径。';

  @override
  String get mediaConfigPreviewUnavailable => '主机未提供请求路径。';

  @override
  String get mediaConfigTargetTitle => '允许将密钥发送到新地址？';

  @override
  String mediaConfigTargetBody(String before, String after) {
    return '服务地址将从 $before 改为 $after。后续请求会将所选密钥发送到新地址。\n\n请确认新地址可信后再继续。主机仍会校验配置。';
  }

  @override
  String get mediaConfigTargetConfirm => '信任新地址并继续';

  @override
  String get mediaVideoLoading => '正在加载视频…';

  @override
  String get mediaVideoCannotPlay => '无法播放此视频，请重试或选择其他应用打开。';

  @override
  String get mediaVideoUnsupported => '此版本不支持在应用内播放视频。请保存到相册或选择其他应用打开。';

  @override
  String get mediaVideoPlay => '播放';

  @override
  String get mediaVideoPause => '暂停';

  @override
  String get mediaVideoSaveFailed => '视频保存失败，请重试。';

  @override
  String get mediaImageLoading => '正在加载图片';

  @override
  String get mediaImageReload => '重新加载';

  @override
  String get mediaImageReloadHint => '仅重新读取文件，不会重新生成或产生费用';

  @override
  String get mediaVideoNoPoster => '轻点播放视频';

  @override
  String mediaSavedFilesCount(int count) {
    return '已将 $count 个文件保存到相册';
  }

  @override
  String get modeSheetTitle => '模式';

  @override
  String get modeKeyTooltip => '切换模式';

  @override
  String get modeWork => '工作';

  @override
  String get modeWorkSubtitle => '与 DSH 协作完成任务';

  @override
  String get modeStartup => '启动时进入';

  @override
  String get nearbyThisChat => '本对话';

  @override
  String get nearbyPermissionTitle => '本对话的权限';

  @override
  String nearbyNewChatDefault(String name) {
    return '新对话默认设置：$name';
  }

  @override
  String get nearbySetAsDefault => '设为新对话的默认设置';

  @override
  String get nearbyManageModels => '管理模型';

  @override
  String nearbyPermissionPill(String name) {
    return '本对话的权限：$name';
  }

  @override
  String get setupAppearanceSoundTitle => '外观与音效';

  @override
  String get setupSoundsHint => '切换选项、收发消息或完成任务时播放提示音。音量跟随媒体音量。';

  @override
  String get setupSoundsHintIos => '切换选项、收发消息或完成任务时播放提示音。音量跟随铃声音量。';

  @override
  String get performanceTitle => '性能';

  @override
  String get performanceAuto => '自动';

  @override
  String get performanceFull => '完整';

  @override
  String get performanceLight => '轻量';

  @override
  String get performanceAutoHint => '根据设备性能调整界面效果';

  @override
  String get performanceFullHint => '保留完整动效';

  @override
  String get performanceLightHint => '减少持续运行的动效，降低资源占用';

  @override
  String get performanceChoiceHint => '手动设置的界面效果和引擎选项优先';

  @override
  String get performanceCooling => '设备温度较高，已减少动效。降温后将自动恢复。';

  @override
  String get performanceEffects => '界面效果';

  @override
  String get performanceAnimations => '界面动效';

  @override
  String get performanceSystemMotion => '系统关闭动画时，这里的动效也会关闭';

  @override
  String get performanceFluid => '交互动效';

  @override
  String get performanceFluidHint => '点按时显示光晕，松手时轻微回弹。打开卡片时，卡片会展开成页面。';

  @override
  String get performanceMotionDetails => '动效细节';

  @override
  String get performanceMotionDetailsHint => '设置文字和工具栏动画';

  @override
  String get performanceTextShimmer => '状态文字扫光';

  @override
  String get performanceTextShimmerHint => 'AI 思考或执行任务时，高光会扫过状态文字';

  @override
  String get performanceTextScramble => '文字乱序动画';

  @override
  String get performanceTextScrambleHint => '标题或状态变化时，字符会短暂打乱再依次显示';

  @override
  String get performanceDynamicToolbar => '弹出工具栏动效';

  @override
  String get performanceDynamicToolbarHint => '工具栏展开和收起时轻微回弹';

  @override
  String get performanceFollowMode => '跟随性能模式';

  @override
  String get performanceRemoteHint => '连接电脑或服务器可减轻本机负担';

  @override
  String get performanceRefresh => '刷新率';

  @override
  String get performanceRefreshMax => '最高';

  @override
  String get performanceRefreshSystem => '系统';

  @override
  String get performanceRefreshHint => '默认选择「最高」，应用在前台时持续请求最高刷新率，耗电更多。「自动」仅在触摸或播放动画时请求高刷。「系统」由系统决定。';

  @override
  String get performanceRefreshHintOhos => '「自动」在滚动或播放动画时请求高刷。「最高」持续请求最高刷新率，可能增加耗电和发热。「系统」由系统决定。';

  @override
  String get performanceFrameCache => '帧缓存';

  @override
  String get performanceFrameCacheHint => '画面更流畅，触控响应可能稍慢';

  @override
  String get searchKwRefreshRate => '刷新率 高刷 120Hz 90Hz 流畅';

  @override
  String get phoneDiagnosticsCollecting => '正在收集…';

  @override
  String get phoneDiagnosticsPacking => '正在打包…';

  @override
  String get phoneDiagnosticsSharing => '正在打开分享…';

  @override
  String get phoneDiagnosticsSaving => '正在存到「下载」…';

  @override
  String get phoneDiagnosticsShare => '分享日志 ZIP';

  @override
  String get phoneDiagnosticsShareHint => '请先检查，再选择分享位置';

  @override
  String get phoneDiagnosticsSave => '保存日志 ZIP';

  @override
  String get phoneDiagnosticsSaveHint => '仅在本机存进 下载/DSH-Go';

  @override
  String get phoneDiagnosticsNote => '包含版本、设备、近期日志和崩溃记录。仅在本机打包，不会自动发送；分享前请检查。';

  @override
  String get phoneDiagnosticsExport => '导出日志（ZIP）';

  @override
  String get phoneSafeMode => '安全模式';

  @override
  String get phoneEngineStartingSafeEllipsis => '正在以安全模式启动…';

  @override
  String get phoneEngineStartingEllipsis => '正在启动…';

  @override
  String get phoneEngineTidyingFilesEllipsis => '正在整理插件文件…';

  @override
  String get phoneEngineStoppingEllipsis => '正在停止…';

  @override
  String get phoneEngineStoppedNextSafe => '已停止，下次以安全模式启动';

  @override
  String get phoneEngineInstallingRuntime => '正在安装运行环境…';

  @override
  String get phoneEngineRuntimeNotInstalled => '运行环境未安装';

  @override
  String get phoneEngineErrorSeeLogs => '本机引擎出错，请打开日志查看原因。';

  @override
  String get phoneEngineTitle => '本机引擎';

  @override
  String get phoneEngineLocal => '本机引擎';

  @override
  String get phoneEngineLogs => '日志';

  @override
  String get phoneEngineAutoStart => '打开 App 时自动启动';

  @override
  String get phoneEngineKeepAlive => '后台运行';

  @override
  String get phoneEngineKeepAliveHint => '防止引擎被系统结束';

  @override
  String get phoneEngineDiagnostics => '诊断';

  @override
  String get phoneEngineDiagnosticsHint => '保存或分享日志 ZIP';

  @override
  String get phoneEngineRuntime => '运行环境';

  @override
  String get phoneEngineArchitecture => '架构';

  @override
  String get phoneEngineStopTitle => '停止引擎？';

  @override
  String get phoneEngineStopBody => '进行中的对话会中断，随时可以再启动。';

  @override
  String get phoneEngineInstallRuntime => '安装运行环境';

  @override
  String get phoneEngineStartAgain => '重新启动';

  @override
  String get phoneEngineStart => '启动';

  @override
  String get phoneEngineRestart => '重启';

  @override
  String get phoneEngineResetFailed => '没能重置';

  @override
  String get phoneEngineReset => '重置运行环境';

  @override
  String get phoneEngineResetHint => '删除对话和文件后重新解压';

  @override
  String get phoneEngineResetTitle => '重置运行环境？';

  @override
  String get phoneResetAlsoDeletes => '/root 目录下未勾选保留的内容会一并清除，包括工作区文件、AGENTS.md 及插件数据（如记忆）。';

  @override
  String get phoneEngineKeepUiSkills => '保留界面配置和技能';

  @override
  String get phoneEngineKeepPluginsSettings => '保留已装插件和设置';

  @override
  String get phoneEngineDeleteReset => '删除并重置';

  @override
  String get phoneEngineNotInstalled => '未安装';

  @override
  String get phoneEngineInstalling => '正在安装';

  @override
  String get phoneEngineStoppedSafe => '已停止，安全模式';

  @override
  String get phoneEngineStartingSafe => '正在以安全模式启动';

  @override
  String get phoneEngineStarting => '正在启动';

  @override
  String get phoneEngineTidyingFiles => '正在整理插件文件';

  @override
  String get phoneEngineRunningProbation => '运行中，试用';

  @override
  String get phoneEngineStartupFailed => '启动失败';

  @override
  String get phoneEngineCrashed => '已崩溃';

  @override
  String get phoneEngineKilled => '被系统结束';

  @override
  String get phoneEngineError => '出错了';

  @override
  String get phoneEngineRuntimeCorrupt => 'App 内的运行环境包已损坏，请重新安装 App';

  @override
  String get phoneEngineExited => '引擎意外退出了';

  @override
  String get phoneEngineRuntimeMissing => '运行环境还没有安装';

  @override
  String get phoneEngineSafeUnsupported => '这个版本的运行环境不支持安全模式，请更新 App';

  @override
  String get phoneEngineRuntimeIncomplete => 'App 内的运行环境包不完整，请重新安装 App';

  @override
  String get phoneLogEmpty => '还没有日志';

  @override
  String get phoneLogShareTitle => 'DSH 引擎日志';

  @override
  String get phoneLogCopyAll => '复制全部';

  @override
  String get phoneBackgroundAllow => '去放行';

  @override
  String get phoneToolScreen => '看屏幕';

  @override
  String get phoneToolCollect => '滚动收集';

  @override
  String get phoneToolTap => '点按';

  @override
  String get phoneToolType => '输入';

  @override
  String get phoneToolScroll => '滑动';

  @override
  String get phoneToolKey => '按键';

  @override
  String get phoneToolTapCoordinates => '点坐标';

  @override
  String get phoneToolHandoff => '交还给你';

  @override
  String get phoneToolOpenApp => '打开 App';

  @override
  String get phoneToolListApps => '查看应用';

  @override
  String get phoneToolIntent => '系统动作';

  @override
  String get phoneToolNotify => '发通知';

  @override
  String get phoneToolClipboard => '剪贴板';

  @override
  String get phoneToolAction => '操作';

  @override
  String get phoneDecisionContinued => '你点了继续';

  @override
  String get phoneDecisionDone => '已执行';

  @override
  String get phoneDecisionAllowed => '你允许了';

  @override
  String get phoneDecisionPauseExpired => '暂停太久';

  @override
  String get phoneDecisionBlocked => '已拦下';

  @override
  String get phoneDecisionTimeout => '超时';

  @override
  String get phoneDecisionUnavailable => '不可用';

  @override
  String get phoneDecisionScreenChanged => '屏幕变了';

  @override
  String get phoneDecisionFailed => '没成功';

  @override
  String get phoneActionLogTitle => '操作记录';

  @override
  String get phoneActionLogSubtitle => '只记做了什么，不记屏幕内容';

  @override
  String get phoneActionLogRefresh => '刷新';

  @override
  String get phoneLogCopyFull => '复制完整日志';

  @override
  String get phoneLogCopied => '完整日志已复制';

  @override
  String get phoneLogCopyFailed => '暂无完整日志';

  @override
  String get phoneActionLogEmpty => '还没有记录';

  @override
  String get phoneActionLogEmptyHint => 'AI 操作手机后，你可以在这里查看做了什么。';

  @override
  String get phoneAppRuleDeny => '禁止操作';

  @override
  String get phoneAppRuleConfirm => '逐步确认';

  @override
  String get phoneAppRuleNormal => '跟随确认方式';

  @override
  String get phoneAppRuleDenyHint => '禁止打开应用、读取屏幕和执行操作。';

  @override
  String get phoneAppRuleConfirmHint => '允许读取屏幕，点按和输入前需确认。';

  @override
  String get phoneAppRuleNormalHint => '移除此应用的单独限制，使用当前确认方式。';

  @override
  String get phoneAppRulesTitle => '应用黑名单';

  @override
  String get phoneAppRulesSubtitle => '禁止操作的应用无法打开或读取。其他应用按所选确认方式执行，标记为「逐步确认」的应用除外。';

  @override
  String get phoneAppRulesUnavailable => '无法读取应用黑名单';

  @override
  String get phoneTryLater => '稍后再试';

  @override
  String get phoneAppRulesChanged => '自定义规则';

  @override
  String get phoneAppRulesDefaults => '默认规则';

  @override
  String get phoneAppRulesDefaultDeny => '默认禁止操作';

  @override
  String get phoneAppRulesDefaultDenyHint => '银行、证券和支付等应用';

  @override
  String get phoneAppRulesAdd => '添加应用';

  @override
  String get phoneAppRulesAddHint => '按应用名称搜索，或手动输入包名。';

  @override
  String get phoneSensitiveActionsNote => '更改应用规则不会解除系统设置、密码和验证码等限制。';

  @override
  String get phoneAppRulesSaveFailed => '未能保存应用规则，请重试。';

  @override
  String get phoneAppRulesAcceptRisk => '确认更改';

  @override
  String get phoneAppRulesPackage => '应用名称或包名';

  @override
  String get phoneAppRulesPackageHint => '未找到应用。可输入完整包名，例如 com.example.app。';

  @override
  String get phoneAlwaysAllowTitle => '旧版免确认';

  @override
  String get phoneAlwaysAllowSwitchHint => '仅跳过以下应用的常规确认。「禁止操作」和「逐步确认」优先。';

  @override
  String get phoneAlwaysAllowWarning => '启用后，以下应用的常规操作将跳过确认。黑名单和敏感操作限制仍然有效。';

  @override
  String get phoneAlwaysAllowConfirm => '启用旧版规则';

  @override
  String get phoneAlwaysAllowRemove => '移除';

  @override
  String get phoneDndRequiresAndroid => '需要 Android 14 及以上';

  @override
  String get phoneDndHiddenScreen => '在单独的后台画面操作';

  @override
  String get phoneNotReadyYet => '还没准备好';

  @override
  String get phoneActionFailedLater => '这次操作没有完成，请稍后再试。';

  @override
  String get phoneDndDisabled => '不打扰模式已关闭';

  @override
  String get phoneDndEnabled => '不打扰模式已启用';

  @override
  String get phoneDndShizukuPermissionFailed => '未获授权，请在 Shizuku「应用管理」里允许 DSH Go';

  @override
  String get phoneDndPairedConnect => '配对成功，点「连接」';

  @override
  String get phoneDndTitle => '不打扰模式';

  @override
  String get phoneDndSubtitle => 'AI 在单独的画面里操作，尽量不占用你正在看的屏幕。';

  @override
  String get phoneDndUnsupported => '这台手机用不了：需要 Android 14 及以上。';

  @override
  String get phoneDndRequirements => '使用条件';

  @override
  String get phoneDndKeepUnlocked => '保持亮屏、解锁。';

  @override
  String get phoneScreenOffPauseTitle => '熄屏时暂停后台任务';

  @override
  String get phoneScreenOffPauseDescription => '后台任务没有正在执行或排队等候的操作时，熄屏会暂停；解锁后需手动继续。如果仍有操作在执行或等待，熄屏会停止任务。';

  @override
  String get phoneDndReactivate => '重启手机后重新激活。';

  @override
  String get phoneDndKeepDebugging => '用 Shizuku 或自连 ADB 时，连接 Wi‑Fi 并保持无线调试开启。';

  @override
  String get phoneReady => '可以用了';

  @override
  String get phoneDndDirectAdb => '自连 ADB';

  @override
  String get phoneDndChannels => '连接方式';

  @override
  String get phoneDndShizukuFor => '装了 Shizuku App 的手机';

  @override
  String get phoneDndSuiFor => 'Magisk 或 KernelSU 装了 Sui 模块';

  @override
  String get phoneDndRootFor => '已 root 的手机';

  @override
  String get phoneDndAdbFor => '不装别的 App，用无线调试';

  @override
  String get phoneDndStateInUse => '使用中';

  @override
  String get phoneDndStateNotReady => '还不能操作';

  @override
  String get phoneDndStateUsable => '已就绪';

  @override
  String get phoneDndStateNeedsGrant => '还未授权';

  @override
  String get phoneDndStateNotRunning => '未运行';

  @override
  String get phoneDndStateNotInstalled => '未安装';

  @override
  String get phoneDndStateNotFound => '未检测到';

  @override
  String get phoneDndStateViaSui => '由 Sui 提供';

  @override
  String get phoneDndStateWaiting => '等待授权';

  @override
  String get phoneDndStateDisconnected => '未连接';

  @override
  String get phoneDndStateNotPaired => '未配对';

  @override
  String get phoneDndShizukuViaSui => '这台手机的 Shizuku 接口由 Sui 提供，请改用 Sui。';

  @override
  String get phoneDndSuiMissing => '未检测到 Sui。请在 Magisk 或 KernelSU 装好 Sui 模块并重启手机后再来。';

  @override
  String get phoneDndSuiStopped => 'Sui 接口不可用，请确认模块已启用并重启手机后重试。';

  @override
  String get phoneDndSuiAllSet => 'Sui 已启动并授权，接下来连接后台屏。';

  @override
  String get phoneDndSuiPermissionFailed => '没能请求 Sui 授权。确认 Sui 模块已启用后再试。';

  @override
  String get phoneDndRootWaiting => '正在等待 root 授权，请在 root 管理器的弹窗里选择。';

  @override
  String get phoneDndRootConnected => 'root 已连上。断开后需回这里重选；若在「更多设置」开启「保持 root 通道」，断开时会自动重新申请。';

  @override
  String get phoneDndRootConnectedKept => 'root 已连上，断开后 DSH Go 会自动重新申请。';

  @override
  String get phoneDndRootRetry => '重新申请 root 授权';

  @override
  String get phoneDndInstallShizuku => '先安装 Shizuku（免费、开源）。';

  @override
  String get phoneDndOpenShizukuSite => '打开 Shizuku 官网';

  @override
  String get phoneDndStartShizuku => '打开 Shizuku，连着 Wi‑Fi 按「通过无线调试启动」走一遍，回来后会自动刷新。';

  @override
  String get phoneDndGrantShizukuHint => 'Shizuku 已在运行，还要给 DSH Go 授权。';

  @override
  String get phoneDndGrantShizuku => '授权给 DSH Go';

  @override
  String get phoneDndShizukuAllSet => 'Shizuku 已启动并授权，接下来连接后台屏。';

  @override
  String get phoneDndShizukuDisconnected => 'Shizuku 已授权，但还没连上后台屏。';

  @override
  String get phoneDndShizukuCompatibility => '这版 Android 与官方版 Shizuku 存在兼容问题。';

  @override
  String get phoneDndPaired => '已配对';

  @override
  String get phoneDndConnected => '已连接';

  @override
  String get phoneDndDeveloperOptionsStep => '开启开发者选项：在「关于手机」连点「版本号」7 次。\n\n小米在「我的设备 → 全部参数与信息」点「OS 版本」，vivo 点「软件版本号」。';

  @override
  String get phoneDndWirelessDebuggingStep => '连上 Wi‑Fi，在开发者选项（多在「系统」或「其他设置」里）开启「无线调试」。';

  @override
  String get phoneDndStartPairingStep => '回到这里点「开始配对」，DSH 会发一条通知。';

  @override
  String get phoneDndGetPairingCodeStep => '在「无线调试」点「使用配对码配对设备」，记下 6 位配对码。';

  @override
  String get phoneDndEnterPairingCodeStep => '下拉通知栏把配对码填进 DSH 通知，配对后点「连接」。';

  @override
  String get phoneDndStartPairing => '开始配对';

  @override
  String get phoneDndPairingNotificationSent => '通知已发出，去「无线调试」里拿配对码';

  @override
  String get phoneDndManualEntry => '手动填写';

  @override
  String get phoneDndConnect => '连接';

  @override
  String get phoneDndManualEntryHint => '如果通知里没有输入框，请在这里点「手动填写」。';

  @override
  String get phoneDndXiaomiUsbHint => '打开「USB 调试（安全设置）」需插入 SIM 卡并登录小米账号。';

  @override
  String get phoneDndEnterCodeTitle => '填写配对码';

  @override
  String get phoneDndCodeLabel => '6 位配对码';

  @override
  String get phoneDndPortLabel => '端口（可不填）';

  @override
  String get phoneDndPortHint => '填写配对弹窗里「IP 地址和端口」冒号后的数字。';

  @override
  String get phoneDndPair => '配对';

  @override
  String get phoneConfirmAsk => '关键操作前确认';

  @override
  String get phoneConfirmTask => '按任务确认';

  @override
  String get phoneConfirmAlways => '无需再确认';

  @override
  String get phoneConfirmAskHint => '首次操作应用或检测到发送、删除等敏感操作时确认。';

  @override
  String get phoneConfirmTaskHint => '选择「本轮允许」后，本任务不再重复询问。';

  @override
  String get phoneConfirmAlwaysHint => '黑名单内的应用禁止操作。其他应用跳过常规确认，敏感操作和逐步确认规则除外。';

  @override
  String get phoneConfirmTitle => '确认方式';

  @override
  String get phoneConfirmAlwaysTitle => '启用「无需再确认」？';

  @override
  String get phoneConfirmAlwaysBody => '此设置适用于后续任务。应用黑名单仍生效，其他应用可直接点按和输入。逐步确认、敏感操作和无法识别的目标仍需确认。';

  @override
  String get phoneConfirmSaveFailed => '未能保存确认方式，请重试。';

  @override
  String get phoneEnableFailed => '手机操控没有开启，请稍后再试。';

  @override
  String get phoneDisableFailed => '手机操控没有关闭，请稍后再试。';

  @override
  String get phoneEnabled => '已开启';

  @override
  String get phoneDisabled => '已关闭';

  @override
  String get phoneOpenAppInfoFailed => '打不开应用信息，请到「设置 → 应用」里找到 DSH Go';

  @override
  String get phoneStopFailed => '没能在这里停止任务，请用屏幕上的控制条或通知里的「停止」。';

  @override
  String get phoneControlTitle => '手机操控';

  @override
  String get phoneControlSubtitle => '让 AI 看屏幕、点按钮和输入文字；你可以随时暂停或停止。';

  @override
  String get phoneControlWorking => '正在操作手机';

  @override
  String get phoneControlTaskNoConfirmHint => '这个任务已设为免确认。你仍可用屏幕上的控制条暂停或停止。';

  @override
  String get phoneControlFloatingBarHint => '用屏幕上的控制条暂停或停止。';

  @override
  String get phoneControlAdvanced => '更多设置';

  @override
  String get phoneDndMoreChannels => '更多连接方式（Root / Sui）';

  @override
  String get phoneDndChangeChannel => '更换连接方式';

  @override
  String get phoneDndPairingHelp => '配对帮助 / 手动填写';

  @override
  String get phoneDndConnectHelp => '连接不上怎么办？';

  @override
  String get phoneDndPairNext => '先在开发者选项开启「无线调试」，再点「开始配对」并按通知填配对码。';

  @override
  String get phoneControlKeepAliveHint => '查看怎样减少系统在后台关闭无障碍服务的情况。';

  @override
  String get phoneControlReadingEllipsis => '正在读取…';

  @override
  String get phoneControlNotReady => '手机操控还没准备好';

  @override
  String get phoneControlNotEnabled => '未开启';

  @override
  String get phoneControlSafeModeNotLoaded => '安全模式下不加载';

  @override
  String get phoneControlLocalOnly => '只有连接到这台手机的本机引擎，才能操作这台手机。';

  @override
  String get phoneControlAfterEngineStarts => '启动本机引擎后即可使用。';

  @override
  String get phoneControlNeedsAccessibility => '还差一步：打开无障碍';

  @override
  String get phoneControlReady => '可以操作手机';

  @override
  String get phoneControlSetup => '开启前要做什么';

  @override
  String get phoneControlAccessibilityService => '无障碍服务';

  @override
  String get phoneControlAccessibilityReconnect => '服务已开启但尚未连接。请稍后重试，或在无障碍设置中关闭再开启「DSH 手机操控」。';

  @override
  String get phoneControlGoSettings => '去设置';

  @override
  String get phoneControlGoEnable => '去开启';

  @override
  String get phoneControlNotifications => '通知';

  @override
  String get phoneControlNotificationsPairingHint => '通知可用于确认操作、停止任务，也可用于填写配对码。';

  @override
  String get phoneControlNotificationsHint => '可在通知里确认操作或点「停止」。';

  @override
  String get phoneControlAllowed => '已允许';

  @override
  String get phoneControlReadScreen => '读一下当前屏幕';

  @override
  String get phoneControlLoading => '读取中';

  @override
  String get phoneControlRules => '操作权限';

  @override
  String get phoneControlRecentActions => '最近操作';

  @override
  String get phoneControlRecentActionsHint => '记录 AI 执行过的操作，不记录屏幕内容。';

  @override
  String get phoneControlAllActions => '全部记录';

  @override
  String get phoneControlModuleNotReady => '这个版本里，手机操控模块还没有就绪';

  @override
  String get phoneControlSafeModeUnavailable => '安全模式下不可用';

  @override
  String get phoneControlSafeModeHint => '安全模式不加载插件，恢复正常模式后可用';

  @override
  String get phoneControlRemoteHost => '当前连的是远程主机';

  @override
  String get phoneControlCapabilities => 'AI 能帮你做什么';

  @override
  String get phoneControlIntents => '设置闹钟、创建日程、打开导航或分享';

  @override
  String get phoneControlNoExtraPermissions => '不用额外权限';

  @override
  String get phoneControlReadToTable => '把屏幕上的文字整理成表格或待办';

  @override
  String get phoneControlNeedsAccessibilityHint => '需要打开无障碍';

  @override
  String get phoneControlTapType => '帮你点按钮、填写文字';

  @override
  String get phoneControlSensitiveHint => '发送或下单前默认会先问你，付款要由你自己完成。';

  @override
  String get phoneDisclosureWhatTitle => '屏幕读取';

  @override
  String get phoneDisclosureWhatBody => '仅在执行指定任务时读取屏幕文字。支持图像的模型还可能接收截图。';

  @override
  String get phoneDisclosureWhoTitle => '数据去向';

  @override
  String get phoneDisclosureWhoBody => '屏幕内容由所选模型处理。使用云端模型时，内容将发送至模型服务商。';

  @override
  String get phoneDisclosureNeverTitle => '默认限制';

  @override
  String get phoneDisclosureNeverBody => '密码、验证码和系统设置需手动处理。AI 默认不操作银行和支付类应用。';

  @override
  String get phoneDisclosureStopTitle => '任务控制';

  @override
  String get phoneDisclosureStopBody => '可通过控制条暂停或停止任务，也可补充指令。操作主屏幕时需保持亮屏并解锁。';

  @override
  String get phoneDisclosureTitle => '手机操控授权';

  @override
  String get phoneDisclosureIntro => '授权后，AI 可按指令点击、滑动或输入文字。';

  @override
  String get phoneDisclosureRestartNote => '开启后，引擎将重启并中断当前回复。';

  @override
  String get phoneDisclosureNotNow => '暂不开启';

  @override
  String get phoneDisclosureAgreeContinue => '同意并继续';

  @override
  String get phoneDisclosureAgreeEnable => '同意并开启';

  @override
  String get phoneCheckUnknown => '不确定';

  @override
  String get phoneCheckYes => '是';

  @override
  String get phoneCheckNotYet => '还没有';

  @override
  String get phoneRomStock => '原生 / 其他';

  @override
  String get phoneRestrictedAccessibility => '无障碍';

  @override
  String get phoneRestrictedOpenAccessibility => '打开无障碍设置';

  @override
  String get phoneRestrictedTryAccessibility => '在「无障碍」中开启「DSH 手机操控」。如系统提示受限，请点按「确定」后继续。';

  @override
  String get phoneRestrictedOpenInfoStep => '返回此页，点按「打开应用信息」。';

  @override
  String get phoneRestrictedBackAccessibility => '返回「无障碍」，开启「DSH 手机操控」。';

  @override
  String get phoneRestrictedMenuStep => '在右上角菜单中选择「允许受限制的设置」，按系统提示验证身份。';

  @override
  String get phoneRestrictedHuaweiAccessibility => 'HarmonyOS 4 及更早版本通常可直接在「无障碍」中开启「DSH 手机操控」。';

  @override
  String get phoneRestrictedVivoNote => '部分 OriginOS 版本将该选项放在「应用信息」页面底部。';

  @override
  String get phoneRestrictedAdvancedStep => '选择「高级设置」，开启「允许受限制的设置」。';

  @override
  String get phoneRestrictedOppoNote => '如 ColorOS 未显示该选项，请先在「无障碍」中确认系统的限制提示，再重新打开「应用信息」。';

  @override
  String get phoneRestrictedHuaweiNote => '如系统提示受限，请参照「原生 / 其他」机型的设置步骤。';

  @override
  String get phoneRestrictedTitle => '允许受限制的设置';

  @override
  String get phoneRestrictedSteps => '步骤';

  @override
  String get phoneRestrictedDiagram => '图示';

  @override
  String get phoneRestrictedOpenInfo => '打开应用信息';

  @override
  String get phoneRestrictedOpenAccessibilityFailed => '无法打开无障碍设置。请在系统设置中搜索「无障碍」。';

  @override
  String get phoneA11yRepairEnable => '无障碍已关闭。请在系统设置中重新开启 DSH 手机操控。';

  @override
  String get phoneA11yRepairReconnect => '无障碍开关已开启，但服务没连上。请在系统设置中关闭后再开启。';

  @override
  String get phoneRestrictedFootnote => '仅在信任应用来源时允许此设置。选项名称和位置可能因系统版本而异。';

  @override
  String get phoneRestrictedAppInfo => '应用信息';

  @override
  String get phoneRestrictedPermissionsManager => '权限管理';

  @override
  String get phoneRestrictedBatterySaver => '省电策略';

  @override
  String get phoneRestrictedAdvanced => '高级设置';

  @override
  String get phoneRestrictedPermissions => '权限';

  @override
  String get phoneRestrictedBattery => '电池';

  @override
  String get phoneRestrictedDiagramAdvanced => '在「应用信息」中选择「高级设置」，开启「允许受限制的设置」。';

  @override
  String get phoneRestrictedDiagramMenu => '在「应用信息」右上角的菜单中选择「允许受限制的设置」。';

  @override
  String get phoneRestrictedCaptionAdvanced => '① 选择「高级设置」';

  @override
  String get phoneRestrictedCaptionMenu => '① 打开右上角菜单';

  @override
  String get phoneRestrictedCaptionToggle => '② 开启「允许受限制的设置」';

  @override
  String get phoneRestrictedCaptionOption => '② 选择「允许受限制的设置」';

  @override
  String get phoneScreenReadFailed => '没能读到屏幕';

  @override
  String get phoneScreenUnknownReason => '原因不明';

  @override
  String get phoneScreenReadFailedHint => '请确认无障碍服务已开启。系统保护的页面（如密码或付款页）不会显示内容。';

  @override
  String get phoneScreenCurrent => '当前屏幕';

  @override
  String get phoneScreenEmpty => '（屏幕上没有可读的文字）';

  @override
  String get phoneScreenReadNote => '这是本次在本机读取到的文字，没有发送给模型。';

  @override
  String get phoneFailureSafeStartup => '安全模式也没能启动';

  @override
  String get phoneFailureSafeStartupHint => '问题多半在全局配置或运行环境';

  @override
  String get phoneFailureKilled => '引擎被系统结束了';

  @override
  String get phoneFailureKilledHint => '多半是内存不足或系统省电';

  @override
  String get phoneFailureLaunch => '本机运行环境未能启动';

  @override
  String get phoneFailureLaunchHint => '查看日志了解原因，或连接远程主机继续使用';

  @override
  String get phoneFailureTawcHint => 'PRoot 启动本机引擎失败，可改用 tawcroot 启动，原有运行环境和数据不受影响。';

  @override
  String get phoneFailureRetryWithTawcroot => '用 tawcroot 启动';

  @override
  String get phoneFailureNoSpaceHint => '清理一些空间后重试';

  @override
  String get phoneFailureStartup => '本机引擎没能启动';

  @override
  String get phoneFailureCrashedEarly => '本机引擎启动后很快退出';

  @override
  String get phoneFailureCrashedLate => '本机引擎运行时意外退出';

  @override
  String get phoneFailureFatal => '引擎报告了致命错误';

  @override
  String get phoneFailureRestore => '恢复配置';

  @override
  String get phoneFailureDisableThirdParty => '停用第三方插件';

  @override
  String get phoneFailureEnterSafe => '进入安全模式';

  @override
  String get phoneFailureStartNormal => '正常启动';

  @override
  String get phoneFailureGlobalPatch => '全局补丁';

  @override
  String get phoneFailureEnvironment => '环境变量';

  @override
  String get phoneSafeMoveAsideTitle => '先移开这些文件？';

  @override
  String get phoneSafeMoveAsideIntro => '它们对所有配置都生效，安全模式也会受影响：';

  @override
  String get phoneSafeMoveAsideNote => '仅重命名（加 .off-时间 后缀），不会删除，修好后可改回。';

  @override
  String get phoneSafeStartDirectly => '直接启动';

  @override
  String get phoneSafeMoveAsideStart => '移开并启动';

  @override
  String get phoneSafeNoRestoreNeeded => '配置和上次正常时一样，无需恢复';

  @override
  String get phoneSafeNoRestoreRecord => '还没有正常运行过的配置记录';

  @override
  String get phoneSafeRestoreTitle => '恢复上次正常的配置？';

  @override
  String get phoneSafeRestoreStart => '恢复并启动';

  @override
  String get phoneSafeRestoredStarting => '已恢复上次正常的配置，正在启动…';

  @override
  String get phoneSafeRestoreFailed => '没能恢复配置，请查看日志后重试。';

  @override
  String get phoneSafeStopIncomplete => '未能确认引擎已停止，配置未改。请查看日志后重试。';

  @override
  String get phoneSafeRestartIncomplete => '配置已生效，但引擎尚未停止，暂未重启。请等它停稳后再启动。';

  @override
  String get phoneSafeRestoreIntro => 'DSH 会回到上次正常运行时的配置：';

  @override
  String get phoneSafeRestoreSettings => '• 设置恢复到当时的版本（现在的另存为备份）';

  @override
  String get phoneSafeRestoreNote => '不卸载插件、无需联网，停用的插件随时可再开。';

  @override
  String get phoneSafeDisableThirdPartyTitle => '停用第三方插件并正常重启？';

  @override
  String get phoneSafeDisableThirdPartyStart => '停用并重启';

  @override
  String get phoneSafeDisableThirdPartyNone => '当前没有已启用的第三方插件';

  @override
  String get phoneSafeDisableThirdPartyIntro => '会从启用列表里移出这些第三方插件，再以正常模式重启：';

  @override
  String get phoneSafeDisableThirdPartyNote => '不会卸载插件、不删对话和设置，随时可在插件管理里重新启用。';

  @override
  String get phoneSafeDisableThirdPartyStarting => '已停用第三方插件，正在正常启动…';

  @override
  String get phoneSafeDisableThirdPartyReopening => '已停用第三方插件，正在重新打开应用以生效…';

  @override
  String get phoneSafeDisableThirdPartyFailed => '未能停用第三方插件，请查看日志后重试。';

  @override
  String get phoneSafeDisableThirdPartySettings => '停用第三方插件并重启';

  @override
  String get phoneSafeLeaveTitle => '恢复正常模式？';

  @override
  String get phoneSafeLeaveBody => '恢复原配置与插件启动；安全模式期间改动的网页版设置不会保留。';

  @override
  String get phoneSafeLeave => '恢复正常模式';

  @override
  String get phoneSafeMovePatch => '移开补丁';

  @override
  String get phoneSafeMoveFiles => '移开文件';

  @override
  String get phoneSafeFailureLog => '失败前后的日志';

  @override
  String get phoneSafeFailureLogEmpty => '没有记录到失败时的输出';

  @override
  String get phoneSafeBannerTitle => '安全模式，插件没有加载';

  @override
  String get phoneSafeBannerProbation => '正在试用正常模式';

  @override
  String get phoneSafeBannerProbationHint => '2 分钟内不再出错就算恢复，否则自动回到安全模式';

  @override
  String get phoneSafeBannerRunningHint => '对话都在，修好配置后恢复正常模式';

  @override
  String get phoneSafeBannerFailedHint => '安全模式也没能启动，去引擎页查看';

  @override
  String get phoneSafeBannerStoppedHint => '引擎已停止，下次启动仍是安全模式';

  @override
  String get phoneSafeRepair => '帮我修复';

  @override
  String get phoneSafeReasonStartup => '连续两次启动失败';

  @override
  String get phoneSafeReasonProbation => '恢复正常后又崩溃了';

  @override
  String get phoneSafeReasonManual => '手动开启';

  @override
  String get phoneSafeNormalSettingsHint => '用原有配置和插件重启';

  @override
  String get phoneSafeStartSettings => '以安全模式启动';

  @override
  String get phoneSafeStartSettingsHint => '不加载插件，排查启动问题';

  @override
  String get phoneSafeAutoSettings => '自动进入安全模式';

  @override
  String get phoneSafeAutoSettingsHint => '连续启动失败时自动启用';

  @override
  String get phoneAccentMist => '雾蓝';

  @override
  String get phoneAccentDaiqing => '黛青';

  @override
  String get phoneAccentDusk => '暮紫';

  @override
  String get phoneAccentTurquoise => '松石';

  @override
  String get phoneAccentAmber => '琥珀';

  @override
  String get phoneAccentGraphite => '石墨';

  @override
  String get phoneAccentCustom => '自定义';

  @override
  String phoneEngineInstallPercent(int percent) {
    return '正在安装，$percent%';
  }

  @override
  String phoneEngineStatusSemantics(String prefix, String status) {
    return '$prefix引擎：$status';
  }

  @override
  String phoneLogLineCount(int count) {
    return '$count 行';
  }

  @override
  String phoneSafeDisableThirdPartySettingsHint(int count) {
    return '停用已启用的 $count 个第三方插件并正常重启，不卸载、不删对话';
  }

  @override
  String phoneLogCopiedLines(int count) {
    return '已复制 $count 行';
  }

  @override
  String phoneAppRuleDefault(String rule) {
    return '默认：$rule';
  }

  @override
  String phoneAppRulesLoosenTitle(String app) {
    return '将「$app」移出黑名单？';
  }

  @override
  String phoneAppRulesSkipStepsTitle(String app) {
    return '取消「$app」的逐步确认？';
  }

  @override
  String phoneDndBrowserFailed(String url) {
    return '打不开浏览器。网址：$url';
  }

  @override
  String phoneDndChannelReady(String channel) {
    return '已通过 $channel 连接，可以开始后台操作';
  }

  @override
  String phoneDndChannelStatus(String channel, String reason) {
    return '$channel，$reason';
  }

  @override
  String phoneDndUsing(String channel) {
    return '正在使用：$channel';
  }

  @override
  String phoneDndSelected(String channel) {
    return '已选择：$channel';
  }

  @override
  String get phoneDndReconnect => '重试连接';

  @override
  String phoneDndEnableWith(String mode) {
    String _temp0 = intl.Intl.selectLogic(mode, {
      'shizuku': '用 Shizuku 开启',
      'sui': '用 Sui 开启',
      'root': '用 Root 开启',
      'adb': '用自连 ADB 开启',
      'other': '启用不打扰模式',
    });
    return '$_temp0';
  }

  @override
  String phoneDndSwitchTo(String mode) {
    String _temp0 = intl.Intl.selectLogic(mode, {
      'shizuku': '改用 Shizuku',
      'sui': '改用 Sui',
      'root': '改用 Root',
      'adb': '改用自连 ADB',
      'other': '改用这个通道',
    });
    return '$_temp0';
  }

  @override
  String phoneControlWorkingApp(String app) {
    return '正在操作「$app」';
  }

  @override
  String phoneControlPolicySummary(int denied, int confirmed) {
    return '禁止操作 $denied 个，逐步确认 $confirmed 个';
  }

  @override
  String phoneControlRemoteHint(String host) {
    return '「$host」上的 DSH 操作不了这台手机，切回「本机」后可用';
  }

  @override
  String phoneRestrictedSubtitle(String place) {
    return '仅在系统限制开启$place服务时，才需要更改应用设置。';
  }

  @override
  String phoneFailurePlugins(String plugins) {
    return '可能和插件「$plugins」有关';
  }

  @override
  String phoneFailureRequired(String components) {
    return '必需组件 $components 没通过启动检查';
  }

  @override
  String phoneSafeRestoreAt(String when) {
    return 'DSH 会回到 $when 正常运行时的配置：';
  }

  @override
  String phoneSafeRestoreDisable(String plugins) {
    return '• 停用：$plugins';
  }

  @override
  String phoneSafeRestoreChanged(String plugins) {
    return '  （$plugins 之后升级过，只能先停用）';
  }

  @override
  String phoneSafeRestoreEnable(String plugins) {
    return '• 重新启用：$plugins';
  }

  @override
  String phoneSafeTodayTime(String time) {
    return '今天 $time';
  }

  @override
  String phoneSafeReasonPlugins(String plugins) {
    return '连续两次启动失败，可疑插件：$plugins';
  }

  @override
  String get phoneListSeparator => '、';

  @override
  String get phonePluginQuoteSeparator => '」「';

  @override
  String phoneEngineRunningAt(String address) {
    return '运行中，$address';
  }

  @override
  String phoneEngineSafeAt(String address) {
    return '安全模式，$address';
  }

  @override
  String get phoneAppRulesLoosenBody => 'DSH 将能读取并操作此应用。自动操作可能导致账号受限或交易风险。';

  @override
  String get phoneAppRulesSkipStepsBody => '此应用将使用当前确认方式。若已选择「无需再确认」，DSH 可直接执行常规操作。';

  @override
  String get phoneResetDeletesChatsWorkspaces => '对话和工作区';

  @override
  String get phoneResetBodyChatsWorkspaces => '会删除对话和工作区，然后重新安装运行环境。';

  @override
  String get phoneResetDeletesWithPlugins => '对话、工作区、插件和设置';

  @override
  String get phoneResetBodyWithPlugins => '会删除对话、工作区、插件和设置，然后重新安装运行环境。';

  @override
  String get phoneResetDeletesWithUi => '对话、工作区、界面配置和技能';

  @override
  String get phoneResetBodyWithUi => '会删除对话、工作区、界面配置和技能，然后重新安装运行环境。';

  @override
  String get phoneResetDeletesEverything => '对话、工作区、插件、设置、界面配置和技能';

  @override
  String get phoneResetBodyEverything => '会删除对话、工作区、插件、设置、界面配置和技能，然后重新安装运行环境。';

  @override
  String phoneEngineStorageDetails(String needed, String free) {
    return '存储空间不足：需要约 $needed MB，当前可用 $free MB';
  }

  @override
  String get phoneControlEnabledRestarting => '已开启，引擎正在重启';

  @override
  String get phoneControlDisabledRestarting => '已关闭，引擎正在重启';

  @override
  String get phoneControlEnabledPending => '已开启，引擎启动后生效';

  @override
  String get phoneReturnAfterDone => '完成后返回 DSH Go';

  @override
  String get phoneReturnAfterDoneHint => '任务结束后收起控制条，回到这段对话看结果。';

  @override
  String get phoneFloatingBar => '悬浮条';

  @override
  String get phoneIdleOpacity => '闲置时不透明度';

  @override
  String get phoneAutoCollapse => '闲置时自动收起';

  @override
  String get phoneAutoCollapseHint => '闲置一会儿自动缩成小球；关闭后仅手动点击才收起';

  @override
  String get phoneEdgeGlow => '屏幕边缘光效';

  @override
  String get phoneEdgeGlowHint => '操控时屏幕四周的流光';

  @override
  String get phoneSystemIsland => '用系统灵动岛显示';

  @override
  String get phoneSystemIslandHint => '在小米超级岛、ColorOS 流体云和荣耀 MagicOS 上，用系统灵动岛替代悬浮条展示进度';

  @override
  String get phoneSystemIslandOff => '请先在系统通知设置中开启「实时活动」。没开启时，进度仍显示在屏幕上的控制条里。';

  @override
  String get phoneSystemIslandUnsupported => '这台手机没有可用的系统灵动岛，用悬浮条';

  @override
  String get phoneDeveloperOptions => '开发者选项';

  @override
  String get phoneDirectEngine => '直接启动本机引擎';

  @override
  String get phoneDirectHint => '实验功能，默认关闭，下次启动生效。\n\n部分机型（如 Android 16）会拦截直接启动，届时自动回退兼容启动，数据不受影响。';

  @override
  String get phoneDirectFailedHint => '直接启动未成功，已自动切回兼容启动。停掉引擎后可重新打开再试。';

  @override
  String get phoneDirectCompatibleHint => '本次已回退兼容启动（原因见上）；选项保留，下次启动再试。';

  @override
  String get phoneDirectStopFirst => '请先停止本机引擎，再切换启动方式。';

  @override
  String get phoneDirectSafeHint => '安全模式使用兼容启动；恢复正常模式后应用此选项。';

  @override
  String get phoneDirectNeedsRuntime => '此选项需要支持直接启动的运行环境。';

  @override
  String get phoneDirectChangeFailed => '未能切换启动方式，请停止本机引擎后重试。';

  @override
  String get phoneTawcEngine => 'tawcroot 加速启动';

  @override
  String get phoneTawcHint => '默认开启，下次启动生效，与「直接启动」二选一。启动提速约 3 倍，装包和 apt 也更快；失败会自动回退兼容启动。\n\n关闭后的首次启动需把硬链接整理回普通文件，耗时略长。';

  @override
  String get phoneTawcFailedHint => 'tawcroot 启动失败，已切回兼容启动。停掉引擎后可重新开启再试。';

  @override
  String get phoneTawcUnavailable => '当前安装包不含 tawcroot，或系统低于 Android 10';

  @override
  String get phoneReturnCompatible => '切回兼容启动';

  @override
  String get phoneDndManualConnect => '按端口连接';

  @override
  String get phoneDndConnectPortLabel => '连接端口';

  @override
  String get phoneDndConnectPortHint => '填写「无线调试」首页上冒号后的端口号，不是配对弹窗里的数字。';

  @override
  String get phonePreviewTitle => '实时查看后台屏';

  @override
  String get phonePreviewDescription => '打开预览时才读取画面。画面只留在手机上，不能从这里点按。';

  @override
  String get phonePreviewConnectFirst => '后台屏还没连上。连接后才能查看画面。';

  @override
  String get phonePreviewNoTask => '暂无正在使用后台屏的任务。任务开始后，可在这里打开预览。';

  @override
  String get phonePreviewOpen => '查看后台屏';

  @override
  String phonePreviewTask(String taskId) {
    return '预览任务 $taskId';
  }

  @override
  String get phonePreviewInUse => '另一个任务的预览正在打开，请先关闭它。';

  @override
  String get phonePreviewOff => '任务已结束，或预览已关闭。';

  @override
  String get phonePreviewUnavailable => '暂时没有可预览的画面；受系统保护的页面不会显示。';

  @override
  String get phonePreviewWaiting => '等待后台屏的新画面';

  @override
  String get phoneViewportTitle => '后台画面的方向';

  @override
  String get phoneViewportDescription => '只影响之后打开的后台画面，不会让当前应用强制旋转。';

  @override
  String get phoneViewportPortrait => '竖屏';

  @override
  String get phoneViewportLandscape => '横屏';

  @override
  String get phoneResumeTask => '允许本对话继续操作手机';

  @override
  String get phoneResumeTaskHint => '只允许接下来的手机操作，不会重复执行做过的动作。';

  @override
  String get phoneResumeTaskFailed => '还不能恢复，上一项操作可能仍未结束。请等它结束后再试。';

  @override
  String phonePausedTask(int task) {
    return '手机任务 $task 已暂停';
  }

  @override
  String get phoneContinueFailed => '暂时不能继续。请在手机解锁后确认任务是否还在。';

  @override
  String phoneStoppedTask(int task) {
    return '手机任务 $task 已停止';
  }

  @override
  String get phoneTaskDrainingHint => '上一项操作还在结束，应用正在关闭它使用的后台画面。';

  @override
  String get phoneTaskCleanupFailedHint => '上一任务的后台画面可能还没关闭，暂时不能开始新的手机操作。';

  @override
  String phoneFinishingTask(int task) {
    return '手机任务 $task 正在结束';
  }

  @override
  String get phoneCleanupRetry => '再次关闭后台画面';

  @override
  String get phoneCleanupRetryFailed => '仍无法确认上一任务的画面已关闭，暂不开始新任务。';

  @override
  String get phoneSelfCheckTitle => '检查手机操控';

  @override
  String get phoneOperatorModelTitle => '用另一个模型操作手机';

  @override
  String get phoneOperatorModelHint => '主模型负责理解你的任务，另一个模型负责决定下一步点哪里、填什么。主模型够快时，可以关掉，避免多等一次。';

  @override
  String get phoneOperatorModelOff => '关闭';

  @override
  String get phoneOperatorModelOffDetail => '主模型直接操作手机';

  @override
  String get phoneSelfCheckTechnicalDetails => '技术详情';

  @override
  String get phoneLocalOcrSummary => '文字在本机识别。结果可能发给你选择的模型；识别组件会收集使用统计。';

  @override
  String get phoneLocalOcrPrivacyDetails => '隐私详情';

  @override
  String get phoneSelfCheckPartial => '只显示实际检查过的项目，未检查的项目不算通过。';

  @override
  String get phoneTraceSelfCheckScope => '本机连读 3 次当前屏幕，并保存、回读各次计时记录（不调用模型），独立于上方后台自检报告。';

  @override
  String get phoneTraceSelfCheckTiming =>
      'T 为本轮读屏发起至执行结束的耗时（不含保存与回读）；Σ 为 3 次读屏区间之和；R = T − Σ。\n\n区间完整有序且 R ≥ 0 时加和通过；实测 0 毫秒保留原值，非零条件单独判断。';

  @override
  String get phoneSelfCheckScope => '基于当前已连通道和临时展示屏；不测应用启动、文字输入、截图、OCR 及主屏受扰。清理通过不代表曾成功创建展示屏。';

  @override
  String get phoneSelfCheckStart => '开始检查';

  @override
  String get phoneSelfCheckCancel => '请求取消';

  @override
  String get phoneSelfCheckRefresh => '刷新状态';

  @override
  String get phoneSelfCheckSave => '保存脱敏报告';

  @override
  String get phoneSelfCheckSaving => '保存中…';

  @override
  String get phoneSelfCheckSaved => '报告已存入 下载/DSH-Go';

  @override
  String get phoneSelfCheckSaveFailed => '没有保存报告，请检查存储空间或文件权限后再试。';

  @override
  String get phoneSelfCheckReportHint => '点击保存才会生成报告。报告不含截图、识别文字、日志、账号或运行标识。';

  @override
  String phoneSelfCheckRunState(String state) {
    String _temp0 = intl.Intl.selectLogic(state, {
      'idle': '尚未开始',
      'running': '部分自检进行中',
      'cleaning': '正在清理（取消不撤销已派发输入）',
      'done': '检查结束，结果见「技术详情」',
      'cancelled': '已取消，已观察到的操作记录保留',
      'other': '状态不可用',
    });
    return '$_temp0';
  }

  @override
  String phoneSelfCheckStepState(String state) {
    String _temp0 = intl.Intl.selectLogic(state, {
      'not_run': '未运行 / 无观察',
      'running': '进行中',
      'pass': '已观察通过',
      'fail': '失败',
      'skipped': '已跳过',
      'unknown': '未确认',
      'cancelled': '已取消',
      'other': '未确认',
    });
    return '$_temp0';
  }

  @override
  String phoneSelfCheckStage(String stage) {
    String _temp0 = intl.Intl.selectLogic(stage, {
      'device': '设备前置条件',
      'channel': '已选通道',
      'display': '临时后台屏创建',
      'input_probe': '触摸接收核验',
      'launch': '应用启动',
      'tree': '控件树',
      'tap': '应用按钮点按',
      'scroll': '应用滚动',
      'back': '应用返回',
      'text_ascii': '固定 ASCII 输入',
      'text_zh': '固定中文输入',
      'capture': '本地图样截图',
      'continuity': '有限受控刷新',
      'main': '有限主屏观察',
      'ocr': '本机 OCR',
      'cleanup': '严格清理',
      'other': '未知项目',
    });
    return '$_temp0';
  }

  @override
  String phoneSelfCheckReason(String reason) {
    String _temp0 = intl.Intl.selectLogic(reason, {
      'busy': '手机或通道正忙。',
      'unsupported': '设备或特权端不支持此自检。',
      'cancelled': '本次请求已取消或失效。',
      'disabled': '手机操控未开启。',
      'locked': '设备已锁屏。',
      'identity': '原运行或通道身份已变化。',
      'invalid': '请求或结果无法核验。',
      'display': '临时展示屏未能确认。',
      'input': '输入送达未确认，不会重放已派发输入。',
      'cleanup': '资源清理未确认，请重连通道后再查。',
      'denied': '系统拒绝了该操作。',
      'timeout': '操作超时，已派发任务仍可能完成。',
      'unavailable': '本机状态或所选通道不可用。',
      'target_unavailable': '无法核实固定目标，请先完成清理再重测。',
      'target_changed': '原目标已变化，请仅继续清理。',
      'target_cleanup': '目标清理未确认，请重连通道后再查。',
      'target_main': '目标曾出现在主屏，已停止后续步骤，请完成清理。',
      'target_readback': '固定目标计数或文本回读不符；请勿重复操作，直接完成清理。',
      'tree_cleanup': '控件树清理未确认，请重连通道后再查。',
      'target_launch': '目标启动被拒或未确认，请检查设备并完成清理。',
      'frame_unavailable': '未取得可用本地图样帧，请清理后再开新自检。',
      'frame_mismatch': '画面与当前目标或阶段不符，请完成清理。',
      'continuity': '有限受控刷新序列未确认（非帧率结果）。',
      'main_changed': '主屏采样点有变化（可能含用户操作），请完成清理；不能据此定因。',
      'main_unchanged': '有限采样点未见变化，采样间隔内是否受扰未知。',
      'main_incomplete': '主屏样本不完整，无法证明未受扰。',
      'not_installed': '本自检未接入 OCR，未测识别。',
      'other': '收到无法识别的结果。',
    });
    return '$_temp0';
  }

  @override
  String get phoneSelfCheckTargetScope =>
      '用普通临时后台屏和固定本地目标，核验启动、控件树与单次点按（不测文字、滚动、截图与 OCR）。\n\n主屏仅记录实测受扰失败、不给通过结论；清理完成不证明曾创建后台屏。';

  @override
  String get phoneSelfCheckProfileChoice => '选择下次自检（不会改变下方报告）';

  @override
  String phoneSelfCheckProfile(String profile) {
    String _temp0 = intl.Intl.selectLogic(profile, {
      'probe_b': '输入接收探针（B）',
      'target_c1': '固定目标自检（C1）',
      'target_c2': '固定输入与画面自检（C2）',
      'other': '未知模式',
    });
    return '$_temp0';
  }

  @override
  String phoneSelfCheckReportProfile(String profile) {
    String _temp0 = intl.Intl.selectLogic(profile, {
      'probe_b': '本次报告：输入接收探针（B）',
      'target_c1': '本次报告：固定目标（C1）',
      'target_c2': '本次报告：固定输入与画面（C2）',
      'other': '本次报告模式未确认',
    });
    return '$_temp0';
  }

  @override
  String get phoneSelfCheckTargetC2Scope =>
      '用固定本机目标核验启动、控件树、单次点按、ASCII / 中文 ACTION_SET_TEXT 整框替换回读、本地图样截图及有限受控刷新（不测 FPS 或流畅度）。\n\n有限主屏样本不能证明采样间全程无扰；不测 OCR、触摸探针、滚动和返回；清理完成不证明曾创建展示屏。';

  @override
  String phoneTaskWaiting(int taskId) {
    return '手机任务 $taskId 正在排队';
  }

  @override
  String phoneTaskWaitingApp(String packageName, int seconds) {
    return '正在等应用 $packageName 空闲，已等 $seconds 秒。';
  }

  @override
  String phoneTaskWaitingUnknown(int seconds) {
    return '还在确认这个任务要操作哪个应用，已等 $seconds 秒。';
  }

  @override
  String phoneTaskWaitingScreen(String screen, int seconds) {
    return '正在等$screen空闲，已等 $seconds 秒。';
  }

  @override
  String get phoneTaskMainResource => '主屏';

  @override
  String get phoneTaskBackgroundResource => '后台屏';

  @override
  String get phoneInterruptionTitle => '上次手机操作没有确认结束';

  @override
  String get phoneInterruptionLoading => '正在读取任务中断记录…';

  @override
  String get phoneInterruptionStorageError => '无法读取或保存任务记录。请重试；后台操作是否结束目前还无法确认。';

  @override
  String get phoneInterruptionCorrupt => '旧操作可能已经生效。修复只会重建损坏的记录，不会重新执行操作。';

  @override
  String get phoneInterruptionRebuild => '修复任务记录';

  @override
  String get phoneInterruptionNoticeTitle => '上次手机任务中途中断';

  @override
  String get phoneInterruptionUnknownAction => '未记录具体操作';

  @override
  String phoneInterruptionHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'App 退出时有 $count 个任务没做完（上面是最近一个），操作结果可能已经发生，请到对应应用里看一眼。',
      one: 'App 退出时这个任务还没做完，操作结果可能已经发生，请到对应应用里看一眼。',
    );
    return '$_temp0\n手机操控照常可用；清掉这条记录不会重做任何操作。';
  }

  @override
  String get phoneInterruptionAcknowledge => '我已核对，继续使用';

  @override
  String get phoneInterruptionRetry => '重试保存或读取';

  @override
  String get phoneInterruptionActionFailed => '尚未确认任务记录已保存，请重试。';

  @override
  String get phoneLocalOcrTitle => '文字识别';

  @override
  String get phoneAutoDismissTitle => '自动点掉弹窗';

  @override
  String get phoneAutoDismissSummary => '等待页面时自动点掉「跳过」「以后再说」「我知道了」等弹窗，省去问模型。';

  @override
  String get phoneLocalOcrUnknown => '暂时无法读取本机文字识别设置，请刷新后再试。';

  @override
  String get phoneLocalOcrDisclosure => '识别在本机完成，截图与文字不发给 Google；Google SDK 会收集机型、应用版本与耗时等统计。';

  @override
  String get phoneLocalOcrDetails =>
      '默认开启。关闭后不会加载或初始化文字识别 SDK，也不再发起新识别（进行中的可能继续收尾）。\n\n截图和识别文字可能发给你配置的模型。关闭不会卸载 SDK，也不承诺清除或停发此前已积累的 SDK 统计。';

  @override
  String get phoneBackgroundParallelTitle => '最多同时运行多少个后台任务';

  @override
  String phoneBackgroundParallelStatus(int configured, int effective, int held) {
    return '设置上限 $configured 个，目前可同时运行 $effective 个，已有 $held 个正在占用。';
  }

  @override
  String get phoneBackgroundParallelDescription => '调低上限不影响运行中的任务；新任务仍需等待应用与主屏空闲。';

  @override
  String phoneBackgroundParallelChoice(int limit) {
    return '最多同时运行 $limit 个任务';
  }

  @override
  String get phoneBackgroundParallelOff => '后台操作已关闭。更改任务上限不会开启它。';

  @override
  String get phoneBackgroundParallelUnsupported => '此设备当前无法使用后台操作。';

  @override
  String get phoneBackgroundParallelConnection => '连接成功后，新的后台任务才可以开始。';

  @override
  String get phoneBackgroundParallelBusy => '后台连接正在准备或维护，暂时不能开始新任务。';

  @override
  String get phoneGateRetest => '重新检查此通道';

  @override
  String get phoneBackgroundParallelSerial => '当前连接只能一个接一个地运行任务。你设置的上限仍会保留。';

  @override
  String phoneSkillBundleRevision(String revision) {
    return '路线版本：$revision';
  }

  @override
  String get phoneSkillReplayReview => '核对手机路线';

  @override
  String get phoneSkillReplaySourceChanged => '本机连接或当前对话已变化，请回到本机对话重新选择。';

  @override
  String get phoneSkillReplayUnavailable => '该路线暂无法在此本机安全执行，仍可作普通技能模板使用。';

  @override
  String get phoneSkillReplayConfirm => '我已核对这条路线与本次选择的 App。';

  @override
  String get phoneSkillReplayToComposer => '放入当前对话';

  @override
  String phoneSkillReplayStartText(String request) {
    return '本机已选择并核对手机路线。请仅调用 mcp__phone__replay，参数 $request。若不可用或被拒绝，交回用户/模型，不要改为普通动作重放。';
  }

  @override
  String get phoneSkillReplayQueue => '发送路线（排队）';

  @override
  String get phoneSkillReplayQueued => '路线已收到或进入队列，还没有确认执行成功。';

  @override
  String get phoneSkillReplaySendUncertain => '没能确认路线发出去了。App 没有自动重发，请回原对话查看。';

  @override
  String get phoneIosServiceTitle => 'iOS 自动化服务';

  @override
  String get phoneIosServiceHint => '授权后按需启动；任务结束自动停服，系统的「Automation Running」提示随之消失。';

  @override
  String get phoneIosSetupHint => '保持 LocalDevVPN 已连接，首次使用时允许 30 分钟操控。';

  @override
  String get phoneIosReturnHint => '任务完成后回到当前对话，并停止手机操控服务。';

  @override
  String get phoneIosNeedsSetup => '运行器未就绪，请检查本机引擎和开发者环境配置。';

  @override
  String get phoneTaskResultReady => '任务完成，查看结果';

  @override
  String get phoneTaskEndedResult => '任务已结束，查看结果';

  @override
  String get phoneBackgroundGuideTitle => '后台确认与返回';

  @override
  String get phoneBackgroundGuideBody => '任务需要你确认时，DSH Go 会尝试显示确认卡片。无法显示时，会尝试发通知或返回 App。请检查系统是否允许通知和后台弹出。';

  @override
  String get phoneBackgroundOemHint => '建议在系统权限页开启「后台弹出界面」（如有，名称因机型而异），可让任务结束后更顺畅地自动返回。';

  @override
  String get phoneBackgroundReturnHint => '如果任务结束后没有自动返回，请点「任务完成，查看结果」通知。没收到通知时，可手动打开 DSH Go。';

  @override
  String get phoneBackgroundGotIt => '知道了';

  @override
  String get phoneBackgroundOpenSettings => '打开系统设置';

  @override
  String get phoneBackgroundNotificationBlocked => '请允许手机操控通知的弹出提醒';

  @override
  String get phonePrivilegedUpgrade => '当前版本暂不支持该特权通道，请更新 DSH Go。';

  @override
  String get phonePrivilegedSui => 'Sui';

  @override
  String get phonePrivilegedRoot => 'Root';

  @override
  String get phonePrivilegedSuiDescription => '走 Sui 模块接口，仅在你主动点击时申请授权。';

  @override
  String get phonePrivilegedRootDescription => '支持 Magisk、KernelSU、APatch；仅在你主动选定后才会首次执行 root 命令。';

  @override
  String get phonePrivilegedRootPrepare => '申请 root 授权';

  @override
  String get phonePrivilegedRootUnchecked => '尚未检查';

  @override
  String get phonePrivilegedGrantRoot => '通过 root 授予';

  @override
  String get phonePrivilegedGrantSui => '通过 Sui 授予';

  @override
  String get phonePrivilegedGrantSuiPermission => '先授权 Sui，再授予权限';

  @override
  String get phonePrivilegedRootRiskTitle => '给 DSH Go root 权限？';

  @override
  String get phonePrivilegedRootRiskBody =>
      'Magisk、KernelSU 或 APatch 将弹出授权。允许后，DSH Go 以 root 运行后台服务。\n\n仅开启「保持 root 通道」时，断开或重启后才自动重新申请。';

  @override
  String phoneKeepTitle(String mode) {
    String _temp0 = intl.Intl.selectLogic(mode, {
      'shizuku': '保持 Shizuku 通道',
      'sui': '保持 Sui 通道',
      'root': '保持 root 通道',
      'adb': '保持自连 ADB 通道',
      'other': '保持这个通道',
    });
    return '$_temp0';
  }

  @override
  String get phoneKeepRootDescription => '连接断开、App 重开或手机重启后，DSH Go 会尝试重新连接。是否授权由 root 管理器决定。';

  @override
  String get phoneKeepSharedDescription => '连接断开、App 重开或手机重启后，DSH Go 会用已有授权尝试重连，不会自动获取新授权。';

  @override
  String get phoneKeepAdbDescription => '断开、重开 App 或重启手机后，DSH Go 用已有的配对在 Wi‑Fi 下自己连回去；有「自动恢复无障碍」的权限时，还会试着打开一次无线调试。';

  @override
  String get phoneKeepRestoring => '正在重新连接';

  @override
  String get phoneKeepWaiting => '等通道可用后再连';

  @override
  String get phoneKeepWaitingService => '等所选服务运行后再连';

  @override
  String get phoneKeepWaitingPermission => '还没有授权；授权后会自己连上';

  @override
  String get phoneKeepWaitingNetwork => '等连上 Wi‑Fi 后再连';

  @override
  String get phoneKeepNotPaired => '还没有配对，请先完成无线调试配对';

  @override
  String get phoneKeepFailed => '未能恢复连接。下次打开 DSH Go 或开始手机任务时会再试。';

  @override
  String get phoneSkillsTitle => '手机技能';

  @override
  String get phoneSkillImport => '导入手机技能';

  @override
  String get phoneSkillImportHint => '选择一个 UTF-8 编码的 .md 文件';

  @override
  String get phoneSkillImportPreview => '导入预览';

  @override
  String get phoneSkillImportPreviewHint => '下方内容会保存为技能；导入时不会运行手机任务。';

  @override
  String get phoneSkillImportConfirm => '确认导入';

  @override
  String get phoneSkillImportDone => '已导入手机技能';

  @override
  String get phoneSkillImportExtension => '请选择 .md 文件。';

  @override
  String get phoneSkillImportEncoding => '文件不是有效的 UTF-8 文本。';

  @override
  String get phoneSkillImportFileTooLarge => '文件太大，最多 96 KiB。';

  @override
  String get phoneSkillImportTextTooLong => '技能文本太长，最多 32,768 个 UTF-16 代码单元。';

  @override
  String get phoneSkillImportReadFailed => '无法读取文件，请重新选择。';

  @override
  String get phoneSkillImportInvalid => '文件不是有效的手机技能。请检查技能信息和正文格式。';

  @override
  String get phoneSkillImportDuplicate => '已有同名技能，不会覆盖。请修改文件里的技能名后再导入。';

  @override
  String get phoneSkillImportCheckList => '保存遇到问题。请先查看列表，确认技能是否已导入。';

  @override
  String get phoneSkillsSummaryNone => '做过的事会在这里变成技能';

  @override
  String phoneSkillsSummary(int count) {
    return '已学会 $count 项';
  }

  @override
  String phoneSkillsSummaryDrafts(int count, int drafts) {
    return '已学会 $count 项，$drafts 份待确认';
  }

  @override
  String get phoneSkillsLearn => '从做过的事里学';

  @override
  String get phoneSkillsLearnHint => '手机任务完成后，DSH Go 可以整理成技能草稿，只有你确认保存后才会使用。';

  @override
  String get phoneSkillsLearnOffHint => '关闭后不再创建新草稿，已保存的技能仍可使用。';

  @override
  String get phoneSkillsTabMine => '我的技能';

  @override
  String phoneSkillsTabDrafts(int count) {
    return '待确认 $count';
  }

  @override
  String get phoneSkillsTabDraftsNone => '待确认';

  @override
  String get phoneSkillsEmpty => '还没有学会的技能。手机操控办成一件事后，DSH 会起草一份，等你收下。';

  @override
  String get phoneSkillsDraftsEmpty => '没有要确认的草稿';

  @override
  String get phoneSkillsFootnote => '技能是给 DSH 看的做事说明：下次做同类的事，它会先读一遍再动手。用得越多，它越熟练。';

  @override
  String phoneSkillStateActive(int uses) {
    return '常用，用了 $uses 次';
  }

  @override
  String get phoneSkillStateTrial => '试用中，还没用它办成过事';

  @override
  String get phoneSkillStateSuspended => '已停用';

  @override
  String get phoneSkillStateSuspendedMisses => '已停用，最近不灵';

  @override
  String get phoneSkillSourceWritten => '手动添加';

  @override
  String get phoneSkillUse => '使用这项技能';

  @override
  String get phoneSkillLearnedTitle => 'DSH 学会了一个新做法';

  @override
  String phoneSkillUpdateTitle(String name) {
    return 'DSH 想改进「$name」';
  }

  @override
  String get phoneSkillAccept => '收下';

  @override
  String get phoneSkillAcceptUpdate => '收下这次修改';

  @override
  String get phoneSkillEditDraft => '改一改';

  @override
  String get phoneSkillDiscard => '不要';

  @override
  String get phoneSkillDiscarded => '没有存这份草稿';

  @override
  String phoneSkillAccepted(String name) {
    return '已收下「$name」，先试用';
  }

  @override
  String get phoneSkillOpenSource => '看那次对话';

  @override
  String get phoneSkillLegacyTitle => '早期存下的';

  @override
  String get phoneSkillLegacyHint => '旧版存下的模板，DSH 不会用它们，可以删掉';

  @override
  String get phoneSkillDelete => '删除技能';

  @override
  String phoneSkillDeleteTitle(String name) {
    return '删除「$name」？';
  }

  @override
  String get phoneSkillDeleteBody => '删了以后 DSH 不再用它做事。';

  @override
  String get phoneSkillRestore => '恢复上一版';

  @override
  String get phoneSkillRestored => '已恢复上一版';

  @override
  String get phoneSkillUseInChat => '在对话里用';

  @override
  String get phoneSkillSaved => '已保存';

  @override
  String get phoneSkillSectionEntry => '入口';

  @override
  String get phoneSkillSectionSteps => '步骤';

  @override
  String get phoneSkillSectionPitfalls => '容易出错的地方';

  @override
  String get phoneSkillSectionSuccess => '怎样算办成';

  @override
  String get phoneSkillSectionHandoff => '什么时候停下交给你';

  @override
  String get phoneSkillFieldName => '名字';

  @override
  String get phoneSkillFieldDescription => '做什么';

  @override
  String get phoneSkillFieldWhen => '什么时候用';

  @override
  String get phoneSkillEditHint => '具体的人名、号码、内容写成 <参数>，DSH 做事时会按这次的要求填进去。';

  @override
  String get phoneSkillRecent => '最近几次';

  @override
  String get phoneSkillRecentNone => '还没用过';

  @override
  String get phoneSkillRecentOk => '办成';

  @override
  String get phoneSkillRecentMiss => '不灵';

  @override
  String get phoneSkillRecentVoid => '不算';

  @override
  String get phoneSkillRecentSeparator => '、';

  @override
  String get phoneSkillErrorChanged => '这项技能在编辑期间已被更新。你的修改没有覆盖新版，请重新打开并核对。';

  @override
  String get phoneSkillErrorInvalid => '无法保存。请检查每一节都有内容，且格式正确。';

  @override
  String get phoneSkillErrorSensitive => '内容含密码、验证码等敏感信息。请删除这些信息后再保存。';

  @override
  String get phoneSkillErrorUnavailable => '手机技能暂时用不了，稍后再试。';

  @override
  String phoneSkillPromoted(String name) {
    return '「$name」用它办成了事，转为常用';
  }

  @override
  String phoneSkillSuspended(String name) {
    return '「$name」最近不灵，先停用了';
  }

  @override
  String get phoneSkillTurnOn => '恢复';

  @override
  String phoneSkillApps(String apps) {
    return '用在 $apps';
  }

  @override
  String get phoneSkillUndo => '撤销';

  @override
  String get searchKwPhoneSkills => '技能、学会、熟练、沉淀、存成技能、做法';

  @override
  String get phoneSkillScriptTitle => '回放脚本';

  @override
  String phoneSkillScriptStepCount(int count) {
    return '$count 步';
  }

  @override
  String get phoneSkillScriptParameters => '参数';

  @override
  String get phoneSkillScriptStepsTitle => '步骤';

  @override
  String phoneSkillScriptParamFrom(String label) {
    return '来自「$label」输入框';
  }

  @override
  String get phoneSkillScriptNote => '脚本是从你成功做过的一次任务里学来的。回放时手机按顺序执行，哪一步对不上就停下，交给模型接着做。';

  @override
  String get phoneSkillScriptRelearn => '应用更新过。下次回放偏离时会重新学。';

  @override
  String phoneSkillStepOpen(String app) {
    return '打开$app';
  }

  @override
  String phoneSkillStepTap(String target) {
    return '点$target';
  }

  @override
  String phoneSkillStepLongPress(String target) {
    return '长按$target';
  }

  @override
  String phoneSkillStepType(String target, String text) {
    return '在$target输入$text';
  }

  @override
  String phoneSkillStepTypeFocused(String text) {
    return '输入$text';
  }

  @override
  String get phoneSkillStepSubmit => '并提交';

  @override
  String phoneSkillStepScroll(String dir) {
    return '向$dir滑';
  }

  @override
  String phoneSkillStepKey(String key) {
    return '按$key';
  }

  @override
  String phoneSkillStepWait(String condition) {
    return '等到$condition';
  }

  @override
  String phoneSkillStepCollect(String target) {
    return '采集$target里的内容';
  }

  @override
  String phoneSkillStepCollectUntil(String target, String until) {
    return '采集$target里的内容，直到出现$until';
  }

  @override
  String get phoneSkillStepRead => '读一下屏幕';

  @override
  String get phoneSkillStepOptional => '（有就做）';

  @override
  String phoneSkillStepExpect(String condition) {
    return '应看到：$condition';
  }

  @override
  String phoneSkillConditionExists(String target) {
    return '出现$target';
  }

  @override
  String phoneSkillConditionGone(String target) {
    return '$target消失';
  }

  @override
  String phoneSkillConditionApp(String app) {
    return '进入$app';
  }

  @override
  String get phoneSkillConditionChanged => '界面变化';

  @override
  String phoneSkillConditionTextEquals(String target, String text) {
    return '$target显示为$text';
  }

  @override
  String get phoneSkillConditionOr => '或';

  @override
  String get phoneSkillConditionAnd => '且';

  @override
  String phoneSkillQuoted(String text) {
    return '「$text」';
  }

  @override
  String get phoneSkillTargetAny => '某个控件';

  @override
  String get phoneSkillTargetFocused => '当前输入框';

  @override
  String phoneSkillTargetWithin(String target, String container) {
    return '$container里的$target';
  }

  @override
  String phoneSkillTargetIndex(String target, int n) {
    return '第 $n 个$target';
  }

  @override
  String get phoneSkillRoleButton => '按钮';

  @override
  String get phoneSkillRoleInput => '输入框';

  @override
  String get phoneSkillRoleList => '列表';

  @override
  String get phoneSkillRoleTab => '标签';

  @override
  String get phoneSkillRoleSwitch => '开关';

  @override
  String get phoneSkillRoleCheckbox => '勾选框';

  @override
  String get phoneSkillRoleImage => '图片';

  @override
  String get phoneSkillRoleLink => '链接';

  @override
  String get phoneSkillDirUp => '上';

  @override
  String get phoneSkillDirDown => '下';

  @override
  String get phoneSkillDirLeft => '左';

  @override
  String get phoneSkillDirRight => '右';

  @override
  String get phoneSkillKeyBack => '返回键';

  @override
  String get phoneSkillKeyHome => '主页键';

  @override
  String get phoneSkillKeyEnter => '回车';

  @override
  String phoneSkillConditionGroup(String text) {
    return '（$text）';
  }

  @override
  String phoneSkillStepPageCap(int pages) {
    return '，最多翻 $pages 页';
  }

  @override
  String phoneSkillStepScrollIn(String target, String dir) {
    return '在$target里向$dir滑';
  }

  @override
  String get phoneSkillScriptRemove => '不再自动回放';

  @override
  String get phoneSkillScriptRemoveTitle => '不再自动回放这个技能？';

  @override
  String get phoneSkillScriptRemoveBody => '脚本会删掉，技能留着，之后由模型一步步做。想找回，可以在技能详情里点「恢复上一版」。';

  @override
  String get phoneSkillScriptRemoveConfirm => '不再回放';

  @override
  String get phoneSkillScriptRemoved => '已改为由模型一步步做';

  @override
  String get phoneSkillScriptRenameTitle => '参数名';

  @override
  String get phoneSkillScriptRenameHint => '模型回放时用这个名字传值';

  @override
  String get phoneSkillScriptRenamed => '已改名';

  @override
  String get phoneSkillScriptGone => '这个技能已经没有回放脚本了。';

  @override
  String get phoneModeTitle => '选择确认方式';

  @override
  String get phoneModeMessage => '可在「设置 → 手机操控」中调整确认方式和应用黑名单。';

  @override
  String get phoneModeAutoNoteTitle => '默认保护';

  @override
  String get phoneModeAutoNote => '默认禁止操作银行和支付类应用。系统设置、密码和验证码需手动处理。';

  @override
  String get phoneYoursTitle => '需手动操作';

  @override
  String get phoneYoursSystem => '系统设置和权限页面';

  @override
  String get phoneYoursSecrets => '密码和验证码';

  @override
  String get phoneYoursOwnApp => 'DSH Go 自身';

  @override
  String get phoneYoursDenyList => '应用黑名单中标记为「禁止操作」的应用';

  @override
  String get phoneUnlockTitle => '解除限制';

  @override
  String get phoneUnlockSubtitle => '让 AI 去做默认由你来做的事';

  @override
  String get phoneUnlockSystem => '系统设置';

  @override
  String get phoneUnlockSystemHint => '含权限页、安装器、安全中心、通知栏';

  @override
  String get phoneUnlockSecrets => '密码和验证码';

  @override
  String get phoneUnlockSecretsHint => '填写密码、验证码和支付密码';

  @override
  String get phoneUnlockOwnApp => 'DSH Go 自身';

  @override
  String get phoneUnlockOwnAppHint => '读取和打开 DSH Go 的界面';

  @override
  String get phoneUnlockBusy => '任务进行中，结束后才能开启';

  @override
  String get phoneUnlockFootnote => '开启后的后果由你承担。建议只在需要时开启，用完关闭。';

  @override
  String get phoneUnlockBanks => '银行、支付类 App';

  @override
  String get phoneUnlockBanksHint => '在「应用黑名单」中管理';

  @override
  String get phoneUnlockNone => '均未开启';

  @override
  String phoneUnlockCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '已开启 $count 项');
    return '$_temp0';
  }

  @override
  String get phoneUnlockedBadge => '已解除限制';

  @override
  String get phoneUnlockConfirmSystemTitle => '允许 AI 操作系统设置？';

  @override
  String get phoneUnlockConfirmSecretsTitle => '允许 AI 填写密码和验证码？';

  @override
  String get phoneUnlockConfirmOwnAppTitle => '允许 AI 读取 DSH Go 自身？';

  @override
  String get phoneUnlockCanTitle => '开启后，AI 可以';

  @override
  String get phoneUnlockRiskTitle => '可能出什么事';

  @override
  String get phoneUnlockDisclaimerTitle => '免责声明';

  @override
  String get phoneUnlockSystemCan1 => '打开和更改系统设置，包括权限、无障碍和开发者选项';

  @override
  String get phoneUnlockSystemCan2 => '在安装器里安装、更新或卸载应用';

  @override
  String get phoneUnlockSystemCan3 => '在安全中心和通知栏里点按，包括通知上的按钮';

  @override
  String get phoneUnlockSystemRisk1 => '网页、消息或文件里的恶意指令可能诱导 AI 关掉保护、给其他应用授权或安装应用';

  @override
  String get phoneUnlockSystemRisk2 => '改错的网络、账号或安全设置，需要你自己改回来';

  @override
  String get phoneUnlockSecretsCan1 => '在密码、验证码和支付密码框里输入';

  @override
  String get phoneUnlockSecretsCan2 => '用它在对话、短信或通知里看到的验证码完成登录或验证';

  @override
  String get phoneUnlockSecretsCan3 => '操作记录里只显示 ••••，不记下填写的内容';

  @override
  String get phoneUnlockSecretsRisk1 => '恶意指令可能诱导 AI 把验证码填到别处，让他人登录你的账号';

  @override
  String get phoneUnlockSecretsRisk2 => '可能完成你并不想要的付款或转账';

  @override
  String get phoneUnlockOwnAppCan1 => '打开 DSH Go 的页面；点按和输入仍然不允许';

  @override
  String get phoneUnlockOwnAppCan2 => '读取 DSH Go 界面上的对话和设置';

  @override
  String get phoneUnlockOwnAppRisk1 => '这些界面里的文字可能夹带误导 AI 的指令';

  @override
  String get phoneUnlockOwnAppRisk2 => '这些界面上的内容会发给模型';

  @override
  String get phoneUnlockDisclaimer1 => '开启后，AI 可以在无人确认的情况下执行上述操作。';

  @override
  String get phoneUnlockDisclaimer2 => 'AI 可能被网页、消息或文件中的内容误导。';

  @override
  String get phoneUnlockDisclaimer3 => '由此造成的账号、资金、数据或设备损失由你自行承担，DSH Go 及其开发者不承担责任。';

  @override
  String get phoneUnlockDisclaimer4 => '建议只在需要时临时开启，用完关闭。';

  @override
  String get phoneUnlockDisclaimer5 => '不建议在存有支付或银行信息的设备上开启。';

  @override
  String get phoneUnlockHold => '我了解风险，开启';

  @override
  String get phoneUnlockHoldHint => '按住按钮约 1.5 秒';

  @override
  String phoneUnlockOnNotice(String name) {
    return '已开启「$name」';
  }

  @override
  String phoneUnlockOffNotice(String name) {
    return '已关闭「$name」';
  }

  @override
  String get searchKwPhoneUnlock => '解除限制,放开限制,密码,验证码,系统设置,自身,风险,免责';

  @override
  String get pluginConfigUnsaved => '未保存';

  @override
  String get pluginConfigSecretSet => '已设置';

  @override
  String get pluginConfigAdvanced => '高级';

  @override
  String get pluginConfigSearchHint => '搜索设置';

  @override
  String get pluginConfigNoMatch => '没有匹配的设置';

  @override
  String get pluginConfigOpenWeb => '在网页版设置';

  @override
  String get pluginConfigOpenWebHint => '插件提供的设置页';

  @override
  String get pluginConfigResetAll => '全部恢复默认';

  @override
  String get pluginConfigResetAllTitle => '将所有设置恢复为默认值？';

  @override
  String get pluginConfigReset => '恢复';

  @override
  String pluginConfigChanges(int count) {
    return '$count 项更改';
  }

  @override
  String get pluginConfigAppliesOnReload => '保存并重新加载插件';

  @override
  String get pluginConfigSaving => '正在保存…';

  @override
  String get pluginConfigReloading => '正在重新加载…';

  @override
  String get pluginConfigApplied => '已生效';

  @override
  String get pluginConfigFailed => '设置未生效';

  @override
  String get pluginConfigRestored => '已恢复原设置';

  @override
  String get pluginConfigStopped => '设置未生效，原设置恢复失败';

  @override
  String get pluginConfigRestore => '恢复原设置';

  @override
  String get pluginConfigDiscard => '放弃';

  @override
  String get pluginConfigNotStarted => '插件未启动';

  @override
  String get pluginConfigNone => '暂无可调整的设置';

  @override
  String get pluginConfigInvalidOperation => '无法应用此更改';

  @override
  String get pluginConfigGone => '插件已停止运行，已刷新设置';

  @override
  String get pluginConfigUnknown => '连接中断，已重新读取设置';

  @override
  String get pluginConfigUnsupported => '暂不支持在这里设置';

  @override
  String get pluginConfigSecretUnbound => '此插件暂不支持在应用内设置';

  @override
  String get pluginConfigListFailed => '无法读取插件清单，请稍后重试';

  @override
  String get pluginConfigListUpdating => '插件清单正在更新，请稍后再试';

  @override
  String get pluginConfigFixed => '已由配置文件指定';

  @override
  String get pluginConfigFixedNote => '此项由配置文件指定，无法在此修改';

  @override
  String get pluginConfigReadOnly => '只读';

  @override
  String pluginConfigEntryTitle(String bundle, String entry) {
    return '$bundle，$entry';
  }

  @override
  String get pluginConfigNameTranslator => '翻译服务';

  @override
  String get pluginConfigNameSessionIndex => '会话索引';

  @override
  String get pluginConfigNameSessionSearchTool => '会话搜索工具';

  @override
  String get pluginConfigNameTerminalService => '终端服务';

  @override
  String get pluginConfigNameTerminalBash => 'Bash 终端';

  @override
  String get pluginConfigNameTerminalPwsh => 'PowerShell 终端';

  @override
  String get pluginConfigNameTerminalTools => '终端工具';

  @override
  String get pluginConfigNameWorktree => '工作树管理';

  @override
  String get pluginConfigNameWorktreeTools => '工作树工具';

  @override
  String get pluginConfigNameRalphWorkflow => '工作流引擎';

  @override
  String get pluginConfigNameRalphTools => 'Ralph 工具';

  @override
  String get plugInputRequired => '请填写此项';

  @override
  String get plugInputInvalidValue => '输入的值无效';

  @override
  String get plugInputNumber => '请输入有效数字';

  @override
  String plugInputBounds(String min, String max) {
    return '请输入 $min–$max 之间的值';
  }

  @override
  String plugInputLength(int min, int max) {
    return '长度需为 $min–$max 个字符';
  }

  @override
  String get plugInputPattern => '格式不正确';

  @override
  String get plugInputDate => '请选择有效日期';

  @override
  String get plugInputTime => '请选择有效时间';

  @override
  String get plugInputUnavailable => '此处不支持该组件';

  @override
  String get plugInputNoPassword => '插件不能使用密码输入框';

  @override
  String get plugInputBadBinding => '输入字段必须绑定到 data 下的路径';

  @override
  String get plugInputDuplicateBinding => '一个字段只能绑定一个输入组件';

  @override
  String get plugInputNamedPattern => '仅支持内置的格式校验';

  @override
  String get plugInputNestedForm => '表单不能嵌套';

  @override
  String get plugInputSubmitMissing => '表单缺少提交操作';

  @override
  String get plugInputTooLarge => '内容过多，请缩短后重试';

  @override
  String get plugInputCheckFields => '请检查标记的项目';

  @override
  String get plugInputFailed => '保存失败，请重试';

  @override
  String get plugInputSubmit => '保存';

  @override
  String get plugInputChoose => '选择';

  @override
  String get plugInputPrevious => '上一页';

  @override
  String get plugInputNext => '下一页';

  @override
  String plugInputDecrease(String label) {
    return '减少$label';
  }

  @override
  String plugInputIncrease(String label) {
    return '增加$label';
  }

  @override
  String plugInputRating(String label, int value, int max) {
    return '$label：$value 分，共 $max 分';
  }

  @override
  String get plugInputFormula => '公式无效或超出上限';

  @override
  String get plugInputDatePicker => '插件日期';

  @override
  String get plugInputTimePicker => '插件时间';

  @override
  String get plugInputChoices => '插件选项';

  @override
  String get plugInputGestureRequired => '此效果需要手动点按才能触发';

  @override
  String get seamsTitle => '应用内界面';

  @override
  String get seamsOverlay => '对话页浮层';

  @override
  String get seamsOverlayNote => '显示在对话上方，内存不足时自动隐藏';

  @override
  String get seamsSidebarPage => '侧栏入口';

  @override
  String get seamsSettingsPage => '插件设置页';

  @override
  String get seamsDetailPage => '插件详情扩展';

  @override
  String get pluginsOperationHostChanged => '主机已切换，未执行';

  @override
  String get pluginsReloadLocal => '重启内核以重载';

  @override
  String get pluginsReloadInterrupts => '会中断正在运行的任务';

  @override
  String pluginsReloadConfirm(String name) {
    return '重载「$name」？';
  }

  @override
  String get pluginsReloadExplanation => '将重启本机内核，重新加载插件。正在运行的任务会中断。';

  @override
  String get pluginsReloadProceed => '重启并重载';

  @override
  String get pluginsReloadRequested => '已请求重启内核';

  @override
  String get pluginsReloadChanged => '主机或插件状态已变化。请刷新后重试。';

  @override
  String get pluginsReloadFailed => '未能重启内核，请查看引擎日志';

  @override
  String get pluginsFile => '文件';

  @override
  String get pluginsChat => '对话';

  @override
  String get pluginsImage => '图片';

  @override
  String get pluginsNamespaceDefaultModel => '默认模型';

  @override
  String get pluginsNamespaceDefaultPreset => '默认预设';

  @override
  String get pluginsNamespaceAgent => '智能体';

  @override
  String get pluginsNamespaceSubagent => '子代理';

  @override
  String get pluginsNamespaceSubagentModels => '子代理模型';

  @override
  String get pluginsNamespaceDeepSeekModel => 'DeepSeek 模型';

  @override
  String get pluginsNamespaceAccountModel => 'DeepSeek 账号模型';

  @override
  String get pluginsNamespaceCustomModels => '自定义模型服务';

  @override
  String get pluginsNamespaceNetwork => '联网';

  @override
  String get pluginsNamespaceWebSearch => '联网搜索';

  @override
  String get pluginsNamespaceSearchApi => '联网搜索接口';

  @override
  String get pluginsNamespaceCommands => '命令执行';

  @override
  String get pluginsNamespacePermissions => '权限';

  @override
  String get pluginsNamespaceThinkingTranslation => '思考翻译';

  @override
  String get pluginsNamespaceTranslation => '翻译';

  @override
  String get pluginsNamespaceLanguage => '语言';

  @override
  String get pluginsNamespaceWebAppearance => '网页版外观';

  @override
  String get pluginsNamespaceWebChat => '网页版对话';

  @override
  String get pluginsNamespaceWebInput => '网页版输入';

  @override
  String get pluginsNamespaceWebSettings => '网页版设置';

  @override
  String get pluginsNamespaceWebGeneral => '网页版通用';

  @override
  String get pluginsNamespaceAutoReview => '自动审查';

  @override
  String get pluginsNamespaceAgentTeam => '智能体团队';

  @override
  String get pluginsOfficialPlugin => '官方插件';

  @override
  String get pluginsLocalUnshareable => '本地安装的插件没有可分享的来源。';

  @override
  String pluginsIncludesPresets(String names) {
    return '含预设「$names」';
  }

  @override
  String get pluginsSecretsUnshareable => '这项配置包含密钥，不能分享。';

  @override
  String pluginsLineCount(int count) {
    return '$count 行';
  }

  @override
  String get pluginsEmptyValue => '空';

  @override
  String get pluginsOnValue => '开';

  @override
  String get pluginsOffValue => '关';

  @override
  String get pluginsOfficialUnavailable => '当前主机未提供此官方插件。';

  @override
  String get pluginsEnabled => '已启用';

  @override
  String get pluginsVersionMismatch => '与分享时的版本不一致';

  @override
  String get pluginsCurrentVersion => '当前版本';

  @override
  String get pluginsNewVersion => '新版本';

  @override
  String pluginsAddedWith(String title) {
    return '随「$title」添加';
  }

  @override
  String pluginsApplyAfterInstall(String detail) {
    return '装好插件后应用，$detail';
  }

  @override
  String get pluginsSettingsReadFailed => '无法读取这台主机的设置，请重试。';

  @override
  String get pluginsSettingUnavailable => '这台主机没有这项设置';

  @override
  String get pluginsSettingsReadOnly => '这台主机的设置是只读的';

  @override
  String get pluginsImportLocal => '从本地导入';

  @override
  String pluginsImportLocalConfirm(String name, String version) {
    return '包名：$name，版本：$version\n\n插件代码将在本机引擎中运行，请只安装可信来源的包。';
  }

  @override
  String get pluginsImportLocalInvalid => '请选择由 npm pack 生成的 .tgz 插件包。';

  @override
  String get pluginsImportLocalTooLarge => '插件包过大：压缩包上限 32 MB，解压后上限 128 MB。';

  @override
  String get pluginsImportLocalReadFailed => '无法读取或写入插件包。请重新选择文件。';

  @override
  String get pluginsImportLocalOnly => '只能导入到本机';

  @override
  String get pluginsReplaceSkill => '替换同名技能';

  @override
  String get pluginsReplaceContent => '替换现有内容';

  @override
  String get pluginsSafeModeInstallBlocked => '安全模式下不能安装插件';

  @override
  String get pluginsHostInstallBlocked => '这台主机不能从这里安装插件';

  @override
  String get pluginsInstallFailed => '安装失败';

  @override
  String get pluginsAfterRestart => '重启后生效';

  @override
  String get pluginsPhoneSkillNotCarried => '已导入文件；手机技能不会随分享生效，要在这台手机上重新学';

  @override
  String get pluginsSettingsChanged => '设置刚被改过';

  @override
  String get pluginsWriteFailed => '无法写入';

  @override
  String get pluginsHostUnreachable => '无法连上主机';

  @override
  String get pluginsFileWriteFailed => '无法写入文件';

  @override
  String get pluginsProfileTitle => 'DSH Go 配置';

  @override
  String get pluginsGistTokenInvalid => 'GitHub 令牌无效，或未授予 Gist 权限。';

  @override
  String pluginsGistCreateHttpFailed(int status) {
    return '无法创建 Gist（HTTP $status）';
  }

  @override
  String get pluginsGistCreateFailed => '无法创建 Gist';

  @override
  String get pluginsGitHubUnreachable => '连不上 GitHub';

  @override
  String get pluginsGitHubTimeout => '连接 GitHub 超时';

  @override
  String get pluginsGistNotFound => '找不到这个 Gist';

  @override
  String get pluginsGistNoProfile => '此 Gist 不包含可导入的配置。';

  @override
  String get pluginsGistReadFailed => '无法读取 Gist，请重试。';

  @override
  String get pluginsListReadFailed => '无法读取插件列表，请重试。';

  @override
  String get pluginsReadingPlugins => '正在读取插件…';

  @override
  String get pluginsDshOfficial => 'DSH 官方';

  @override
  String get pluginsOfficialToggleOnly => '官方组件只能开关、不能卸载，对这台主机所有对话生效';

  @override
  String get pluginsOfficial => '官方';

  @override
  String get pluginsNoThirdParty => '尚未安装第三方插件。';

  @override
  String get pluginsPluginsDescription => '插件能给 DSH 加工具、记忆和模型';

  @override
  String get pluginsBrowseMarket => '逛逛插件市场';

  @override
  String get pluginsLoading => '正在加载';

  @override
  String get pluginsIslandClosed => '插件界面已关闭';

  @override
  String get pluginsReopen => '重新打开';

  @override
  String pluginsOpenBrowserHost(String host) {
    return '在浏览器打开 $host？';
  }

  @override
  String get pluginsSearch => '搜索插件';

  @override
  String get pluginsMarketLoading => '正在载入插件目录…';

  @override
  String get pluginsMarketLoadFailed => '插件目录没打开';

  @override
  String get pluginsMarketInvalid => '目录格式有误';

  @override
  String pluginsMarketCount(int count, String source) {
    return '$count 个插件，来自 $source';
  }

  @override
  String get pluginsHideWeb => '隐藏网页版插件';

  @override
  String pluginsShowWebCount(int count) {
    return '显示 $count 个网页版插件';
  }

  @override
  String get pluginsNoCategoryPlugins => '这个分类下没有插件';

  @override
  String pluginsNoSearchResults(String query) {
    return '没有找到「$query」';
  }

  @override
  String pluginsFailureDetails(String title) {
    return '$title，点开查看';
  }

  @override
  String get pluginsFeatured => '推荐';

  @override
  String pluginsInstalledRemoteRestart(String name, String host) {
    return '已安装「$name」，重启$host上的 DSH 后生效';
  }

  @override
  String pluginsInstalledNamed(String name) {
    return '已安装「$name」';
  }

  @override
  String get pluginsInstallCancelled => '已取消安装';

  @override
  String pluginsInstallFailureNamed(String name, String reason) {
    return '「$name」$reason';
  }

  @override
  String get pluginsRestartRequired => '需要重启引擎';

  @override
  String pluginsRestartExplanation(String name) {
    return '重启引擎后「$name」生效，进行中的回复会中断。';
  }

  @override
  String get pluginsRestartEngine => '重启引擎';

  @override
  String get pluginsAllowBuildScripts => '允许构建脚本？';

  @override
  String get pluginsBuildScriptPackages => '下面这些包要在安装时运行脚本：';

  @override
  String pluginsBuildScriptWarning(String host) {
    return '脚本将以 DSH 权限在$host运行，可读写文件和联网。\n\n仅在你信任此插件时允许。';
  }

  @override
  String get pluginsThisDevice => '这台设备';

  @override
  String get pluginsAllowRetry => '允许并重试';

  @override
  String pluginsUpdateNamed(String name) {
    return '更新「$name」？';
  }

  @override
  String pluginsUninstallNamed(String title) {
    return '卸载「$title」？';
  }

  @override
  String pluginsUninstallExplanation(String host) {
    return '将从$host移除该插件，数据和设置会保留。';
  }

  @override
  String get pluginsThisHost => '这台主机';

  @override
  String get pluginsUninstall => '卸载';

  @override
  String pluginsUninstalledNamed(String title) {
    return '已卸载「$title」';
  }

  @override
  String get pluginsRestartNow => '立即重启';

  @override
  String get pluginsUninstallFailed => '无法卸载';

  @override
  String get pluginsThatComputer => '那台电脑';

  @override
  String get pluginsCommandAfterInstall => '装好后重启那台电脑上的 DSH，再回来刷新';

  @override
  String get pluginsError => '出错';

  @override
  String get pluginsInventoryTitle => '插件清单';

  @override
  String get pluginsGlobalPlugins => '全局插件';

  @override
  String get pluginsAgentPresets => 'Agent 预设';

  @override
  String get pluginsInventoryReadFailed => '无法读取插件清单，请重试。';

  @override
  String pluginsComponentCount(int count) {
    return '$count 个组件';
  }

  @override
  String pluginsEnabledCount(int count) {
    return '$count 个已启用';
  }

  @override
  String pluginsErrorCount(int count) {
    return '$count 个出错';
  }

  @override
  String get pluginsNoPlugins => '没有插件';

  @override
  String get pluginsNoMatchingPlugins => '未找到匹配的插件。试试其他关键词。';

  @override
  String get pluginsPresetLoadFailed => '这个预设没能加载';

  @override
  String get pluginsPresetNoPlugins => '这个预设没有插件';

  @override
  String get pluginsStandard => '标准';

  @override
  String get pluginsMinimal => '精简';

  @override
  String pluginsDefaultPresetName(String name) {
    return '$name（默认）';
  }

  @override
  String get pluginsSystemComponents => '系统组件';

  @override
  String pluginsCount(int count) {
    return '$count 个';
  }

  @override
  String get pluginsSource => '来源';

  @override
  String get pluginsDisableCondition => '禁用条件';

  @override
  String get pluginsProvidedByPreset => '由预设提供';

  @override
  String get pluginsDetailsTitle => '插件详情';

  @override
  String pluginsPackageInfoError(String error) {
    return '包信息有误：$error';
  }

  @override
  String get pluginsInstalling => '安装中';

  @override
  String get pluginsGet => '获取';

  @override
  String get pluginsLoadingCannotCancel => '正在加载插件，这一步不能取消';

  @override
  String get pluginsInstallDuration => '约需一两分钟，可以先离开';

  @override
  String get pluginsViewInstallLogs => '查看安装日志';

  @override
  String get pluginsViewDetails => '查看详情';

  @override
  String get pluginsCopyCommand => '复制命令';

  @override
  String get pluginsCommandCopied => '命令已复制';

  @override
  String get pluginsMissingFiles => '插件文件缺失，重新安装可修复';

  @override
  String get pluginsNotDshPlugin => '此包不是有效的 DSH 插件，无法加载。';

  @override
  String get pluginsIncompatible => '与当前 DSH 版本不兼容，未加载';

  @override
  String pluginsRequiresDshVersion(String requiredVersion, String currentVersion) {
    return '需要 DSH $requiredVersion，当前 $currentVersion，未加载';
  }

  @override
  String pluginsLoadFailure(String reason) {
    return '加载失败：$reason';
  }

  @override
  String get pluginsUnknownReason => '暂时无法确定原因。';

  @override
  String pluginsBundleProblem(String reason) {
    return '有问题：$reason';
  }

  @override
  String pluginsRefreshFailure(String reason) {
    return '刷新失败：$reason';
  }

  @override
  String get pluginsTitle => '插件';

  @override
  String get pluginsRefresh => '刷新';

  @override
  String get pluginsOpenHomepage => '打开插件主页';

  @override
  String get pluginsDshDiscover => 'DSH 插件发现';

  @override
  String get pluginsDshDiscoverHint => '在 DSH 网页版启用「自定义插件索引」，再添加可信的目录地址。App 不会自动添加目录或安装插件。';

  @override
  String get pluginsMarketTitle => '插件市场';

  @override
  String get pluginsConnectToManage => '连接引擎后即可管理插件。';

  @override
  String get pluginsSafeModeOperationsBlocked => '安全模式下无法安装或卸载插件。';

  @override
  String pluginsRelayToggleOnly(String host) {
    return '通过中转连接时只能启停插件。如需安装，请在「$host」上操作。';
  }

  @override
  String get pluginsInstallThisPhone => '安装到：本机';

  @override
  String pluginsInstallHost(String host) {
    return '安装到：$host';
  }

  @override
  String get pluginsOfflineDescription => '引擎运行后显示已装插件，插件市场现在就能逛';

  @override
  String get pluginsIconChanged => '桌面图标已选择，回到桌面后更新';

  @override
  String get pluginsIconChangeFailed => '无法更换，请稍后重试';

  @override
  String get pluginsTheme => '主题';

  @override
  String get pluginsColors => '配色';

  @override
  String get pluginsFeatureIcons => '功能图标';

  @override
  String get pluginsAppIcon => '桌面图标';

  @override
  String get pluginsCustomColor => '自定义';

  @override
  String pluginsColorLabel(String label) {
    return '配色：$label';
  }

  @override
  String get pluginsCoral => '珊瑚';

  @override
  String get pluginsRouge => '胭脂';

  @override
  String get pluginsOchre => '赭石';

  @override
  String get pluginsMoss => '苔绿';

  @override
  String get pluginsLake => '湖蓝';

  @override
  String get pluginsIndigo => '靛紫';

  @override
  String get pluginsHue => '色相';

  @override
  String get pluginsFollowWallpaper => '跟随壁纸';

  @override
  String get pluginsAllowHighPower => '允许后台高耗电';

  @override
  String pluginsVivoBatteryPath(String app) {
    return '电池 › 后台耗电管理 › $app';
  }

  @override
  String get pluginsXiaomiBatterySetting => '省电策略：无限制';

  @override
  String pluginsXiaomiBatteryPath(String app) {
    return '应用管理 › $app › 省电策略';
  }

  @override
  String get pluginsHuaweiBatterySetting => '允许后台活动';

  @override
  String pluginsHuaweiBatteryPath(String app) {
    return '电池 › 应用启动管理 › $app';
  }

  @override
  String get pluginsOppoBatterySetting => '允许后台行为';

  @override
  String pluginsOppoBatteryPath(String app) {
    return '电池 › 应用耗电管理 › $app';
  }

  @override
  String get pluginsSamsungBatterySetting => '电池：不受限制';

  @override
  String pluginsSamsungBatteryPath(String app) {
    return '应用程序 › $app › 电池';
  }

  @override
  String get pluginsVivoBatteryStep => '打开「允许后台高耗电」';

  @override
  String pluginsXiaomiBatteryFullPath(String app) {
    return '应用设置 › 应用管理 › $app › 省电策略 › 无限制';
  }

  @override
  String get pluginsXiaomiAutostart => '同一页打开「自启动」';

  @override
  String get pluginsHuaweiBatteryStep => '关闭「自动管理」，打开「允许后台活动」';

  @override
  String get pluginsOppoBatteryStep => '打开「允许后台行为」';

  @override
  String get pluginsSamsungBatteryStep => '选择「不受限制」';

  @override
  String get pluginsBackgroundTitle => '后台运行';

  @override
  String get pluginsBackgroundDescription => '让对话在后台也能跑完';

  @override
  String get pluginsSystem => '系统';

  @override
  String get pluginsSystemBatteryOptimization => '系统电池优化';

  @override
  String get pluginsStayOnline => '保持在线';

  @override
  String get pluginsKeepEngineNotification => '保留「引擎运行中」通知';

  @override
  String pluginsLockInRecents(String app) {
    return '在最近任务里锁定 $app';
  }

  @override
  String get pluginsPhoneBrands => '各品牌';

  @override
  String get pluginsOtherBrands => '其他品牌';

  @override
  String pluginsConnectedHost(String host) {
    return '已连接（$host）';
  }

  @override
  String pluginsConnectionError(String error) {
    return '连接失败：$error';
  }

  @override
  String get pluginsConnecting => '正在连接';

  @override
  String get pluginsDiagnosticsCopied => '已复制诊断信息';

  @override
  String get pluginsDiagnostics => '诊断';

  @override
  String get pluginsDiagnosticsDescription => '反馈问题时附上，不含 Key 和令牌';

  @override
  String get pluginsAddress => '地址';

  @override
  String get pluginsExport => '导出';

  @override
  String get pluginsNotifications => '通知';

  @override
  String get pluginsNotificationSettingsFailed => '打不开系统设置，请前往「设置 › 应用 › DSH Go › 通知」开启';

  @override
  String get pluginsSystemNotificationsOff => '系统通知已关闭';

  @override
  String get pluginsBackgroundNoAlerts => '后台运行时收不到任何提醒';

  @override
  String get pluginsApprovalNotificationsOff => '「等你确认」通知已关闭';

  @override
  String get pluginsBackgroundNoApprovalAlerts => '后台运行时，待确认操作不会提醒';

  @override
  String get pluginsDoneNotificationsOff => '「一轮结束」通知已关闭';

  @override
  String get pluginsBackgroundNoDoneAlerts => '后台运行时，任务完成或出错不会提醒';

  @override
  String get pluginsTurnOn => '去开启';

  @override
  String get pluginsNotificationsDescription => '完成回复或需要你确认时提醒';

  @override
  String get pluginsAllowNotifications => '允许通知';

  @override
  String get pluginsNotificationsAndBanners => '系统通知与顶部横幅';

  @override
  String get pluginsAlerts => '提醒';

  @override
  String get pluginsRemoteAlertsRequirement => '接收远程主机提醒，需保持 App 运行且在线';

  @override
  String get pluginsTurnComplete => '一轮完成';

  @override
  String get pluginsReplyPreview => '附带回复的开头';

  @override
  String get pluginsErrorOrStopped => '出错或被停下';

  @override
  String get pluginsErrorOrStoppedDescription => '请求失败、引擎重启或被停止';

  @override
  String get pluginsApprovalDescription => '运行命令、改文件等需要批准';

  @override
  String get pluginsQuestions => '向你提问';

  @override
  String get pluginsQuestionsDescription => 'AI 需要你回答';

  @override
  String get pluginsSystemSettings => '系统设置';

  @override
  String get pluginsLockScreenPrivacy => '锁屏不显示对话内容';

  @override
  String get pluginsSoundBannerLockScreen => '声音、横幅与锁屏';

  @override
  String get pluginsEnableFloatingNotifications => '横幅不弹时，开启「悬浮通知」';

  @override
  String get pluginsPersonalPreferences => '个人偏好';

  @override
  String get pluginsPreferencesDescription => '新对话会照这里的要求回答';

  @override
  String get pluginsPreferencesHint => '比如：用中文回答，我主要写 Flutter';

  @override
  String get pluginsSaving => '正在保存';

  @override
  String get pluginsShareLink => '分享链接';

  @override
  String get pluginsInstallPlugin => '安装插件';

  @override
  String get pluginsImportProfile => '导入配置';

  @override
  String get pluginsImportTo => '导入到';

  @override
  String get pluginsInstallTo => '安装到';

  @override
  String get pluginsVerification => '校验';

  @override
  String get pluginsSize => '大小';

  @override
  String get pluginsVerified => '校验通过';

  @override
  String get pluginsVerificationMismatch => '校验不一致';

  @override
  String get pluginsCannotVerify => '无法校验';

  @override
  String get pluginsVerifying => '校验中';

  @override
  String get pluginsPresets => '预设';

  @override
  String get pluginsSkills => '技能';

  @override
  String get pluginsAdded => '新增';

  @override
  String get pluginsModified => '修改';

  @override
  String get pluginsNoChanges => '无需改动';

  @override
  String get pluginsUnavailable => '不可用';

  @override
  String get pluginsHostProfileReadFailed => '无法读取这台主机的配置，请重试。';

  @override
  String get pluginsAlreadyMatches => '这台主机上已经是这样了';

  @override
  String get pluginsUnsuccessful => '没成功';

  @override
  String get pluginsSkipped => '已跳过';

  @override
  String get pluginsView => '查看';

  @override
  String get pluginsImport => '导入';

  @override
  String get pluginsHostPluginsReadFailed => '无法读取这台主机的插件，请重试。';

  @override
  String pluginsUpdateTo(String version) {
    return '更新到 $version';
  }

  @override
  String pluginsImportCount(int count) {
    return '导入 $count 项';
  }

  @override
  String get pluginsImporting => '正在导入';

  @override
  String get pluginsInstallingActive => '正在安装';

  @override
  String pluginsImportFailedCount(int count) {
    return '$count 项没成功';
  }

  @override
  String get pluginsCouldNotInstall => '无法安装';

  @override
  String get pluginsEngineRestartToApply => '重启引擎后生效';

  @override
  String pluginsRemoteRestartToApply(String host) {
    return '重启$host上的 DSH 后生效';
  }

  @override
  String pluginsImportedCount(int count) {
    return '已导入 $count 项';
  }

  @override
  String get pluginsLocalPluginUnshareable => '本地安装的插件无法分享';

  @override
  String get pluginsSharePlugin => '分享插件';

  @override
  String pluginsPluginCount(int count) {
    return '$count 个插件';
  }

  @override
  String pluginsSettingsCount(int count) {
    return '$count 项设置';
  }

  @override
  String pluginsPresetCount(int count) {
    return '$count 个预设';
  }

  @override
  String pluginsSkillCount(int count) {
    return '$count 个技能';
  }

  @override
  String get pluginsNothingSelected => '未选择内容';

  @override
  String get pluginsNext => '下一步';

  @override
  String get pluginsNothingToShare => '没有可以分享的内容';

  @override
  String get pluginsProfileReadFailed => '无法读取配置，请重试。';

  @override
  String get pluginsShareProfile => '分享配置';

  @override
  String pluginsFileCount(int count) {
    return '$count 个文件';
  }

  @override
  String get pluginsShareNeedsUpdate => '需要更新 App 才能打开';

  @override
  String get pluginsShareUnusable => '这个分享码无法使用';

  @override
  String get pluginsShareDamaged => '这个分享码不完整或已损坏';

  @override
  String get pluginsShareFileReadFailed => '无法读取这个文件，请重试。';

  @override
  String get pluginsShareOpenFailed => '无法打开这个分享码';

  @override
  String get pluginsPluginShareTitle => 'DSH Go 插件';

  @override
  String get pluginsShareSheetOpenFailed => '无法打开分享';

  @override
  String get pluginsSavePermissionDenied => '没有存储权限，没能保存';

  @override
  String get pluginsSaveAsFile => '存为文件';

  @override
  String get pluginsGistLinkReady => '已生成 Gist 链接';

  @override
  String get pluginsTooLargeShareFile => '内容较多，以文件分享';

  @override
  String get pluginsGenerateLink => '生成链接';

  @override
  String get pluginsGitHubToken => 'GitHub 令牌';

  @override
  String get pluginsGistPermissionNeeded => '需要 gist 权限';

  @override
  String get pluginsGenerateGistLink => '用 Gist 生成链接';

  @override
  String pluginsUpdateCurrentWarning(String to) {
    return '更新会先卸载当前版本，再装 $to。\n\n若安装失败，插件会被移除，需手动重装。';
  }

  @override
  String pluginsUpdateVersionWarning(String from, String to) {
    return '更新会先卸载 $from，再装 $to。\n\n若安装失败，插件会被移除，需手动重装。';
  }

  @override
  String pluginsUninstalledRestartLocal(String title) {
    return '已卸载「$title」，重启引擎后完全移除';
  }

  @override
  String pluginsUninstalledRestartRemote(String title, String host) {
    return '已卸载「$title」，重启$host上的 DSH 后完全移除';
  }

  @override
  String get pluginsEnableFailed => '无法启用';

  @override
  String get pluginsDisableFailed => '无法停用';

  @override
  String get pluginsEnabledRestartLocal => '已启用，重启引擎后生效';

  @override
  String pluginsEnabledRestartRemote(String host) {
    return '已启用，重启$host上的 DSH 后生效';
  }

  @override
  String get pluginsDisabledRestartLocal => '已停用，重启引擎后生效';

  @override
  String pluginsDisabledRestartRemote(String host) {
    return '已停用，重启$host上的 DSH 后生效';
  }

  @override
  String pluginsRelayCommandInstruction(String host) {
    return '经 DSH Remote 中转时仅支持开关插件，请在$host终端运行：';
  }

  @override
  String get pluginsPermissionLocalThirdParty =>
      '插件以 DSH 权限运行，不受工作区沙箱限制：可读写文件、执行命令，读取 API Key 与已授权手机存储。\n由第三方提供，DSH 官方未审核。';

  @override
  String get pluginsPermissionLocalTrusted => '插件以 DSH 权限运行，不受工作区沙箱限制：可读写文件、执行命令，读取 API Key 与已授权手机存储。\n请只安装你信任的插件。';

  @override
  String get pluginsPermissionRemoteThirdParty => '插件以 DSH 权限运行，不受工作区沙箱限制：可读写文件、执行命令并读取 API Key。\n由第三方提供，DSH 官方未审核。';

  @override
  String get pluginsPermissionRemoteTrusted => '插件以 DSH 权限运行，不受工作区沙箱限制：可读写文件、执行命令并读取 API Key。\n请只安装你信任的插件。';

  @override
  String pluginsSelectedLinkCount(int count) {
    return '已选 $count 项，可生成分享链接';
  }

  @override
  String pluginsSelectedFileCount(int count) {
    return '已选 $count 项，以文件分享';
  }

  @override
  String get pluginsListSeparator => '、';

  @override
  String pluginsActionFailure(String action, String reason) {
    return '$action：$reason';
  }

  @override
  String pluginsInventorySemantics(String title, String status) {
    return '$title，$status';
  }

  @override
  String pluginsSettingsChanges(String shown, int count) {
    return '$shown 等 $count 项';
  }

  @override
  String get pluginsLoadStatus => '加载状态';

  @override
  String get pluginsLoadPartial => '部分生效';

  @override
  String get pluginsLoadFailed => '加载失败，请重试。';

  @override
  String get pluginsLoadNotReady => '尚未就绪';

  @override
  String get pluginsLoadMetadata => '元数据诊断';

  @override
  String pluginsLoadRunningCount(int running, int total) {
    return '$running / $total 个组件运行中';
  }

  @override
  String get pluginsLoadUnreported => '状态未报告';

  @override
  String get pluginsLoadNoRuntimeDetail => '主机未返回运行时错误详情，请查看引擎日志。';

  @override
  String get pluginsLoadRemoteLogs => '请在这台主机上查看引擎日志。';

  @override
  String get connectorsTitle => '连接器与 MCP';

  @override
  String get connectorsEntrySubtitle => '官方连接器的账号，和主机上的 MCP 服务器';

  @override
  String get connectorsHint => '飞书、钉钉这些官方连接器，和主机上运行的 MCP 服务器。点开一个连接器登录它的账号。';

  @override
  String get connectorsAccounts => '账号';

  @override
  String get connectorsServers => 'MCP 服务器';

  @override
  String get connectorsEmpty => '还没有连接器或 MCP 服务器';

  @override
  String get connectorsEmptyHint => '在插件里打开飞书、钉钉、Notion 这类官方连接器，或在主机配置里加 MCP 服务器';

  @override
  String get connectorsFailed => '没成功，请重试';

  @override
  String get connectorsActions => '更多操作';

  @override
  String get connectorsProbe => '测试连接';

  @override
  String get connectorsRestart => '重启';

  @override
  String get connectorsStateConnected => '已连接';

  @override
  String get connectorsStateConnecting => '连接中';

  @override
  String get connectorsStateAuthorize => '需要授权';

  @override
  String get connectorsStateFailed => '出错了';

  @override
  String get connectorsStateStopped => '已停止';

  @override
  String get connectorsRemoved => '已从配置里删除，清理没完成';

  @override
  String connectorsProbeOk(int ms) {
    return '连通了，用了 $ms 毫秒';
  }

  @override
  String get connectorsProbeFailed => '没连通';

  @override
  String connectorsTools(int count) {
    return '提供 $count 个工具';
  }

  @override
  String get connectorsToolsTruncated => '工具太多，只列出了一部分';

  @override
  String connectorsStateTools(int count) {
    return '已连接，$count 个工具';
  }

  @override
  String get connectorsStateCredentials => '缺少凭据';

  @override
  String get plugslotsSurfaceComposerTools => '加号面板';

  @override
  String get plugslotsSurfaceSessionActions => '对话操作';

  @override
  String get plugslotsSurfaceTurnNote => '回复底部';

  @override
  String get plugslotsSurfaceComposerActions => '输入框按钮';

  @override
  String get plugslotsSurfaceMessageActions => '消息菜单';

  @override
  String get plugslotsSurfaceComposerStrip => '状态条';

  @override
  String get plugslotsSurfacePanel => '面板';

  @override
  String get plugslotsNativeUi => '原生界面';

  @override
  String plugslotsIssueCount(int count) {
    return '$count 项有误';
  }

  @override
  String get plugslotsAllGood => '正常';

  @override
  String plugslotsViewSize(String size) {
    return '视图 $size';
  }

  @override
  String plugslotsInvokeMs(int ms) {
    return '响应 $ms ms';
  }

  @override
  String get plugslotsLastView => '最近视图';

  @override
  String get plugslotsLastInvoke => '最近响应';

  @override
  String get plugslotsProblems => '问题';

  @override
  String get plugslotsNoProblems => '没有问题';

  @override
  String plugslotsWantsDraft(String plugin) {
    return '允许「$plugin」读取输入框内容？';
  }

  @override
  String plugslotsWantsClipboard(String plugin) {
    return '允许「$plugin」读取剪贴板内容？';
  }

  @override
  String plugslotsWantsBoth(String plugin) {
    return '允许「$plugin」读取输入框和剪贴板内容？';
  }

  @override
  String get plugslotsWantsWhen => '仅在你点按该插件时读取。';

  @override
  String get plugslotsAllow => '允许';

  @override
  String plugslotsNoResponse(String plugin) {
    return '「$plugin」未响应';
  }

  @override
  String plugslotsFailed(String plugin) {
    return '「$plugin」运行出错';
  }

  @override
  String get plugslotsNeedsChat => '请先打开一个对话';

  @override
  String plugslotsFromPlugin(String plugin) {
    return '来自「$plugin」';
  }

  @override
  String get plugslotsPanelOffline => '无法连接插件';

  @override
  String plugslotsIssueTrimmed(int max) {
    return '超过 $max 字，已截断';
  }

  @override
  String get plugslotsIssueNewerProtocol => '请更新应用后重试';

  @override
  String plugslotsIssueUnknownEffect(String name) {
    return '不支持的效果「$name」';
  }

  @override
  String get plugslotsIssueLate => '插件响应超过 3 秒，已忽略本次结果';

  @override
  String get plugslotsIssueHttps => '仅支持 HTTPS 链接';

  @override
  String plugslotsIssueUnknownPage(String page) {
    return '未找到页面「$page」';
  }

  @override
  String get plugslotsIssueThrottled => '提示过于频繁，已跳过';

  @override
  String get plugslotsIssueMissing => '缺少必填项';

  @override
  String get plugslotsIssueDuplicate => 'id 重复，已跳过';

  @override
  String plugslotsWantsMessage(String plugin) {
    return '允许「$plugin」读取这条回复？';
  }

  @override
  String get plugslotsCodeInvalidManifest => '声明有误，已停用原生界面';

  @override
  String get plugslotsCodeInvalidField => '格式不正确，已跳过';

  @override
  String get plugslotsCodeUnknownField => '未知字段，已忽略';

  @override
  String get plugslotsCodeUnknownSurface => '暂不支持此位置，已忽略';

  @override
  String get plugslotsCodeTooMany => '超出数量上限，已隐藏多余项';

  @override
  String get plugslotsCodeTooLong => '文字太长，已截断';

  @override
  String get plugslotsCodeNoHandler => '插件尚未处理此项，暂不显示';

  @override
  String get plugslotsCodeUndeclared => '此项未在插件清单中声明，已忽略';

  @override
  String get plugslotsCodeViewFile => '无法读取视图文件';

  @override
  String get plugslotsCodeBadEffect => '动作格式不正确，已跳过';

  @override
  String plugslotsCodeViolation(int count) {
    return '出错 $count 次';
  }

  @override
  String get plugslotsCodeDegraded => '错误过多，已停用。下次启动时恢复。';

  @override
  String get plugslotsCodeTimeout => '插件响应超时';

  @override
  String get plugslotsCodeRateLimited => '操作过于频繁，请稍后重试';

  @override
  String get plugslotsCodeNotFound => '插件已停用或不存在';

  @override
  String get plugslotsCodePluginError => '插件出错';

  @override
  String get plugslotsCodeInvalidView => '视图有误';

  @override
  String get plugslotsCodeLimit => '订阅数量超出上限';

  @override
  String get plugslotsCodeOther => '其他问题';

  @override
  String get plugslotsCodeUnknownEffect => '不支持的动作，已略过';

  @override
  String get plugslotsNotDone => '未完成';

  @override
  String get plugslotsWorking => '进行中';

  @override
  String get plugslotsTapToCancel => '点按取消';

  @override
  String get plugslotsCodeTooManyPending => '还有两项操作未完成';

  @override
  String get plugslotsCodeNoStream => '连接已断开';

  @override
  String plugslotsVoiceAsk(String plugin) {
    return '允许「$plugin」使用麦克风检测你是否在说话？';
  }

  @override
  String get plugslotsVoiceWhen => '朗读时，如果检测到你说话，就会停止朗读。音频仅在本机处理，不保存也不上传。';

  @override
  String get plugslotsVoiceDeny => '不允许';

  @override
  String get plugslotsVoiceSwitch => '说话时停止朗读';

  @override
  String get plugslotsPickerUnavailable => '此设备暂不支持文件选择';

  @override
  String get plugslotsPickerBusy => '请先完成当前文件选择';

  @override
  String plugslotsPickerLimit(int count) {
    return '最多选择 $count 个文件，每个不超过 8 MiB，总计不超过 16 MiB。';
  }

  @override
  String get plugslotsPickerFailed => '无法将文件发送给插件，请重试。';

  @override
  String get plugslotsWebPlacesTitle => '网页版界面';

  @override
  String get plugslotsPlaceBesideComposer => '输入框旁';

  @override
  String get plugslotsPlaceHeader => '对话顶栏';

  @override
  String get plugslotsPlaceMessages => '消息内';

  @override
  String get plugslotsPlaceOverlay => '浮层';

  @override
  String get plugslotsPlaceSidebar => '侧栏';

  @override
  String get plugslotsPlaceRightbar => '右侧栏';

  @override
  String get plugslotsPlaceFiles => '文件预览';

  @override
  String get plugslotsPlaceSettings => '设置';

  @override
  String get plugslotsPlacePlugins => '插件页';

  @override
  String get plugslotsPlaceNewChat => '新对话页';

  @override
  String get plugslotsPlaceElsewhere => '其他位置';

  @override
  String get plugslotsPlaceUnknown => '插件的网页界面';

  @override
  String get plugslotsChatEntry => '插件';

  @override
  String plugslotsChatWebFrom(String names) {
    return '网页插件，$names';
  }

  @override
  String get plugViewInvalid => '插件界面有误';

  @override
  String get plugViewEmpty => '暂无数据';

  @override
  String get plugViewImageUnavailable => '图片无法显示';

  @override
  String get plugViewUnavailableList => '列表无法显示';

  @override
  String get plugViewUnavailableKeyValue => '信息无法显示';

  @override
  String get plugViewUnavailableProgress => '进度无法显示';

  @override
  String get plugViewUnavailableTable => '表格无法显示';

  @override
  String get plugViewUnavailableActions => '按钮无法显示';

  @override
  String plugViewFrom(String name) {
    return '来自 $name';
  }

  @override
  String plugViewUnknownTone(String value) {
    return '未知 tone $value，已忽略；可用：good, warn, bad, info, muted';
  }

  @override
  String plugViewBadActionId(String value) {
    return '动作 id $value 无效，已禁用此元素的点击操作';
  }

  @override
  String plugViewBadAction(String shape) {
    return '动作必须为 id 字符串或 $shape，已忽略';
  }

  @override
  String plugViewArgsLimit(int limit) {
    return '动作参数超过 $limit 字节，已忽略';
  }

  @override
  String plugViewUnknownIcon(String value) {
    return '未知图标 $value，已使用默认图标';
  }

  @override
  String plugViewExpectedItems(String shape) {
    return '必须是数组，每项的格式为 $shape';
  }

  @override
  String plugViewSkippedItem(String shape) {
    return '格式应为 $shape，已跳过此项';
  }

  @override
  String get plugViewBadMax => 'max 必须大于 0，已使用默认值 100';

  @override
  String plugViewColumnLimit(int first, int second) {
    return '$first 列，超过上限 $second';
  }

  @override
  String plugViewFirstColumns(int limit) {
    return '只显示前 $limit 列';
  }

  @override
  String plugViewFirstRows(int limit) {
    return '只显示前 $limit 行';
  }

  @override
  String get plugViewOnePrimary => '每个视图只能有一个主按钮，其余按普通按钮显示';

  @override
  String get plugViewBadImageSource => '图片仅支持插件资源 asset:<路径>（PNG、JPG、WebP、GIF）或 data:image/…';

  @override
  String get plugViewBadAspect => 'aspect 必须在 0.25 到 4 之间，已忽略';

  @override
  String plugViewImageTooLarge(int limit) {
    return 'data: 图片超过 $limit 字节';
  }

  @override
  String get plugViewImageDecode => '无法解码图片，仅支持 PNG、JPEG、WebP 和 GIF';

  @override
  String get plugViewImagePixels => '图片尺寸超出限制：宽和高均不得超过 4096 像素，总像素数不得超过 400 万';

  @override
  String plugViewTooDeep(int limit) {
    return 'JSON 嵌套超过 $limit 层';
  }

  @override
  String get plugViewV2Content => '插件内容';

  @override
  String plugViewVersionFallback(String version) {
    return '暂不支持视图版本 $version，已切换到兼容模式';
  }

  @override
  String plugViewStyleInvalid(String values) {
    return '样式无效，支持 $values';
  }

  @override
  String get plugViewStyleReserved => '此样式为应用保留，已忽略';

  @override
  String get plugViewStyleContainerOnly => '此样式仅用于 stack 和 row';

  @override
  String get plugViewStyleTextOnly => '此样式仅用于 text、metric 和 callout';

  @override
  String plugViewContrastAdjusted(String mode, String before, String after, String minimum) {
    return '$mode：$before 已校正为 $after，对比度至少 $minimum:1';
  }

  @override
  String get plugViewRichLimit => '富文本超出上限，已截断';

  @override
  String plugViewBadTrend(int max) {
    return 'trend 必须包含 2–$max 个数值（允许 null），已忽略';
  }

  @override
  String plugViewGalleryPicture(int index) {
    return '第 $index 张';
  }

  @override
  String get readListUpdating => '正在更新，暂时显示上次结果';

  @override
  String get readListOffline => '当前离线，显示上次结果';

  @override
  String get readListFailed => '更新失败，显示上次结果';

  @override
  String get remoteHostedErrNetwork => '没能连上分享服务，请检查网络后重试。';

  @override
  String get remoteHostedErrTooLarge => '对话太大，无法生成链接。请少选一些消息，或改为分享文件。';

  @override
  String get remoteHostedErrRateLimited => '分享太频繁，稍后再试';

  @override
  String get remoteHostedErrCreate => '没能生成分享链接，请稍后重试。';

  @override
  String get remoteHostedErrUnavailable => '分享服务暂时不可用，稍后再试';

  @override
  String get remoteHostedErrGone => '分享链接已过期或被删除，请让发送人重新分享。';

  @override
  String get remoteHostedErrForbidden => '没有权限删除这个链接';

  @override
  String get remoteHostedErrBroken => '分享链接不完整或已损坏，请让发送人重新复制完整链接。';

  @override
  String get remoteChat => '对话';

  @override
  String get remoteHostedTtlWeek => '7 天';

  @override
  String get remoteHostedTtlMonth => '30 天';

  @override
  String get remoteHostedTtlForever => '永久';

  @override
  String get remoteRestoreDefault => '恢复默认';

  @override
  String get remoteLinkCopied => '已复制链接';

  @override
  String get remoteSwitchToPhone => '切回本机';

  @override
  String get remoteHostedUpdateRequired => '当前版本不支持打开此链接，请更新 DSH Go。';

  @override
  String get remoteHostedCannotOpen => '这个链接无法打开';

  @override
  String get remoteOpening => '正在打开…';

  @override
  String get remoteHostedNeverExpires => '永久有效';

  @override
  String get remoteHostedExpired => '已过期';

  @override
  String get remoteHostedExpiresToday => '今天到期';

  @override
  String get remoteHostedExpiresTomorrow => '明天到期';

  @override
  String remoteHostedExpiresOn(String date) {
    return '$date到期';
  }

  @override
  String get remoteHostedDeleteTitle => '删除这个链接？';

  @override
  String remoteHostedDeleteBody(String title) {
    return '删除成功后，其他人将无法用原链接打开「$title」。';
  }

  @override
  String get remoteHostedLinkDeleted => '已删除链接';

  @override
  String get remoteUndo => '撤销';

  @override
  String get remoteHostedMyLinks => '我的分享链接';

  @override
  String get remoteHostedNoLinks => '还没有分享链接。生成对话分享链接后，会显示在这里。';

  @override
  String get remoteHostedErrDeleteNetwork => '没能停止分享，请检查网络后重试。';

  @override
  String get remoteHostedErrDelete => '没能停止分享，链接可能仍可打开。请稍后重试。';

  @override
  String get remoteDirectoryPickerTitle => '选择文件夹';

  @override
  String get remoteDirectoryChoose => '选择';

  @override
  String get remoteDirectoryDefault => '默认工作目录';

  @override
  String get remoteDirectoryHome => '主目录';

  @override
  String get remoteDirectoryPhoneStorage => '手机存储';

  @override
  String get remoteDirectoryDownloads => '下载';

  @override
  String get remoteDirectoryDownloadsPath => '手机存储/Download';

  @override
  String get remoteDirectoryDocuments => '文档';

  @override
  String get remoteDirectoryDocumentsPath => '手机存储/Documents';

  @override
  String get remoteDirectoryLocations => '位置';

  @override
  String get remoteDirectoryRecent => '最近';

  @override
  String get remoteDirectoryEnterPath => '输入路径';

  @override
  String get remoteDirectoryGo => '前往';

  @override
  String get remoteDirectoryAbsolutePath => '写完整路径，如 /root/workspace 或 C:/Users/me';

  @override
  String get remoteDirectoryNewFolder => '新建文件夹';

  @override
  String remoteDirectoryParentCaption(String name) {
    return '在「$name」里';
  }

  @override
  String get remoteDirectoryFolderName => '文件夹名称';

  @override
  String get remoteDirectoryRoot => '根目录';

  @override
  String get remoteDirectoryErrCreate => '没能新建文件夹';

  @override
  String get remoteDirectoryNoSubfolders => '这里没有子文件夹';

  @override
  String get remoteDirectoryHideHidden => '收起隐藏文件夹';

  @override
  String remoteDirectoryShowHidden(int count) {
    return '显示 $count 个隐藏文件夹';
  }

  @override
  String get remoteDirectoryTruncated => '文件夹太多，只列出了前面一部分';

  @override
  String get remoteWorkspaceAdd => '添加工作区';

  @override
  String remoteWorkspaceAdded(String name) {
    return '已添加「$name」';
  }

  @override
  String get remoteWorkspaceErrAdd => '没能添加工作区';

  @override
  String get remoteWorkspaceNoChats => '没有对话';

  @override
  String remoteWorkspaceChatCount(int count) {
    return '$count 个对话';
  }

  @override
  String get remoteWorkspaceErrRename => '没能重命名';

  @override
  String remoteWorkspaceRemoved(String name) {
    return '已移除「$name」';
  }

  @override
  String get remoteWorkspaceErrRemove => '没能移除工作区';

  @override
  String get remoteWorkspaceRename => '重命名工作区';

  @override
  String get remoteWorkspaceName => '工作区名称';

  @override
  String get remoteWorkspaceNameRequired => '起个名字';

  @override
  String remoteWorkspaceRemoveTitle(String name) {
    return '移除「$name」？';
  }

  @override
  String get remoteWorkspaceRemoveBody => '文件夹和对话都会保留';

  @override
  String get remoteWorkspaceRemove => '移除';

  @override
  String get remoteWorkspace => '工作区';

  @override
  String get remoteWorkspaceNewChatHere => '在这里新建对话';

  @override
  String get remoteWorkspaceUnpin => '取消置顶';

  @override
  String get remoteWorkspaceGroup => '分组';

  @override
  String get remoteWorkspaceUngrouped => '未分组';

  @override
  String get remoteWorkspaceRemoveAction => '移除工作区';

  @override
  String get remoteWorkspaceNewGroup => '新建分组';

  @override
  String get remoteWorkspaceGroupName => '分组名称';

  @override
  String remoteDirectoryPhonePath(String path) {
    return '手机存储/$path';
  }

  @override
  String get remoteDirectoryInvalidName => '名字里不能有「/」';

  @override
  String get remoteWorkspaceErrNameConflict => '已有同名的工作区';

  @override
  String get remoteWorkspaceErrInvalidPath => '这个文件夹不能用作工作区';

  @override
  String get remoteWorkspaceErrNotFound => '这个工作区已经不在了';

  @override
  String get remoteDirectoryErrUnreadable => '打不开这个文件夹';

  @override
  String get remoteDirectoryErrExists => '已经有同名的文件夹';

  @override
  String get remoteDirectoryErrUnavailable => '这台主机不能在这里浏览文件夹';

  @override
  String get remoteWorkspaceErrUnsupported => '这台主机不支持这个操作';

  @override
  String get remoteWorkspaceAllChats => '全部对话';

  @override
  String remoteWorkspaceSwitcherSemantics(String name) {
    return '工作区：$name。切换工作区';
  }

  @override
  String get remoteWorkspaceManage => '管理工作区';

  @override
  String get remoteWorkspaceErrLoad => '没能读取工作区';

  @override
  String get remoteWorkspaceEmpty => '还没有工作区';

  @override
  String get remoteWorkspaceEmptyHint => '把常用的文件夹加进来';

  @override
  String remoteWorkspaceCount(int count) {
    return '$count 个工作区';
  }

  @override
  String remoteDirectoryConfirmFolder(String action, String name) {
    return '$action「$name」';
  }

  @override
  String remoteHostedMonthDate(String month, int day) {
    return '$month 月 $day 日';
  }

  @override
  String remoteHostedYearDate(int year, String month, int day) {
    return '$year 年 $month 月 $day 日';
  }

  @override
  String get remoteNetworkDetails => '网络详情';

  @override
  String get dsImportTitle => '从 DeepSeek 导入对话';

  @override
  String dsImportHint(int max) {
    return 'DeepSeek 里的历史对话会导进这个工作区，每段成为一个会话，一次最多 $max 段。';
  }

  @override
  String get dsImportUnavailable => '这台主机不支持导入 DeepSeek 对话';

  @override
  String get dsImportFromAccount => '从主机登录的 DeepSeek 账号导入';

  @override
  String get dsImportFromAccountHint => '主机会向 DeepSeek 申请导出对话，下载后再导入。通常要等几分钟。';

  @override
  String get dsImportFromArchive => '选择导出的 ZIP';

  @override
  String get dsImportFromArchiveHint => '在 DeepSeek 设置里「导出所有历史对话」得到的文件';

  @override
  String get dsImportStarting => '正在开始…';

  @override
  String get dsImportExporting => 'DeepSeek 正在准备导出…';

  @override
  String dsImportDownloading(String received, String total) {
    return '正在下载导出 $received / $total MB';
  }

  @override
  String dsImportProgress(int done, int total) {
    return '正在导入 $done / $total';
  }

  @override
  String get dsImportKeepsWritten => '中途取消或断开，已导入的对话会保留';

  @override
  String dsImportDone(int count) {
    return '导入了 $count 段对话';
  }

  @override
  String dsImportSkipped(int count) {
    return '$count 段没能导入';
  }

  @override
  String dsImportOmitted(int count) {
    return '超过一次的上限，还有 $count 段没导入';
  }

  @override
  String get dsImportOpen => '打开第一段';

  @override
  String get dsImportCancelled => '已取消，已导入的对话会保留';

  @override
  String get dsImportInterrupted => '连接断了，已导入的对话会保留，可以再导一次';

  @override
  String get dsImportFailed => '导入失败，请重试';

  @override
  String get dsImportBusy => '主机上已经有一个导入在进行，稍后再试';

  @override
  String get dsImportSignedOut => '请确认主机已登录正确的 DeepSeek 账号，而且账号里有对话。';

  @override
  String get dsImportExportTimeout => 'DeepSeek 导出太久没完成，请稍后再试';

  @override
  String get dsImportExportFailed => '没能下载 DeepSeek 的对话导出，请稍后重试。';

  @override
  String get dsImportTooLarge => '文件太大，超过了主机允许的上限';

  @override
  String get dsImportNotExport => '这不是 DeepSeek 导出的 ZIP，或者文件损坏了';

  @override
  String get dsImportEmpty => '导出里没有对话';

  @override
  String get dsImportNoWorkspace => '这个工作区已经不在了';

  @override
  String get dsImportPhaseExport => '导出';

  @override
  String get dsImportPhaseDownload => '下载';

  @override
  String get dsImportPhaseWrite => '写入';

  @override
  String get dsImportWriting => '正在写入会话';

  @override
  String get stateWorkspaceFilesHint => '已上传到当前工作区的文件：';

  @override
  String get stateRemoteUploadNameInvalid => '主机不支持这个文件名。请去掉特殊字符，或把文件名改短后重试。';

  @override
  String get stateRemoteUploadWorkspaceUnavailable => '当前对话的工作目录不可写，请换一个可写的工作区再上传。';

  @override
  String get stateRemoteUploadWorkspaceChanged => '对话的工作目录变了。请核对上传位置后再试。';

  @override
  String get stateRemoteUploadLimit => '主机拒绝了这个文件，请检查文件大小或稍后重试。';

  @override
  String get stateRemoteUploadUnsupported => '这台主机不支持文件上传，请更新主机上的 Remote 插件后重连';

  @override
  String get stateRemoteUploadTooLarge => '文件超过远程上传协议的大小上限';

  @override
  String get riskDontShowAgain => '不再提示';

  @override
  String get riskAskAi => '向 AI 了解风险';

  @override
  String get riskConfirmAlwaysAction => '确认启用';

  @override
  String get riskFullAccessAction => '开启完全权限';

  @override
  String get riskAutoReviewAction => '开启自动审查';

  @override
  String get riskAllowForChatTitle => '允许本对话中的所有命令和文件改动？';

  @override
  String get riskAllowForChatBody => '仅在当前对话中，AI 执行命令和修改文件前不再请求确认。可在输入框上方关闭。';

  @override
  String get riskAllowForChatAction => '本对话都允许';

  @override
  String get askAiTooltip => '问 AI';

  @override
  String get askAiHelpTitle => '使用帮助';

  @override
  String askAiAboutApp(String question) {
    return '关于 DSH Go：$question';
  }

  @override
  String askAiWithGuide(String question) {
    return '关于 DSH Go：$question\n请根据附件中的使用说明回答。';
  }

  @override
  String get askAiNoGuide => '当前主机没有 DSH Go 使用说明，AI 的回答可能不准确。';

  @override
  String get askAiQuestionOverview => 'DSH Go 能做什么？我该从哪里开始？';

  @override
  String get askAiQuestionPhoneControl => 'AI 如何操作我的手机？有哪些风险？';

  @override
  String get askAiQuestionPhoneAlways => '「无需再确认」和「关键操作前确认」有什么区别？应用黑名单如何生效？';

  @override
  String get askAiQuestionAppRules => '如何管理应用黑名单？允许操作银行和支付应用有哪些风险？';

  @override
  String get askAiQuestionFullAccess => '开启「完全权限」后，AI 能做什么？有哪些风险？';

  @override
  String get askAiQuestionPhoneFiles => '开启「访问手机文件」后，AI 能读写哪些文件？如何关闭？';

  @override
  String get askAiQuestionAllowForChat => '「本对话都允许」适用于哪些操作？如何关闭？';

  @override
  String get askAiQuestionPlugins => '插件能做什么？安装第三方插件前要注意什么？';

  @override
  String get askAiQuestionRemote => '如何连接自己的电脑或服务器？与在本机运行有什么区别？';

  @override
  String get setupDiscardKeptTitle => '放弃恢复保留的数据？';

  @override
  String get setupDiscardKeptBody => '继续安装会丢弃这次未能恢复的数据，操作无法撤销。如果还需要这些数据，请先取消。';

  @override
  String get phoneRuntimeUpgradeBase => '新引擎和现有 Linux 环境可能不兼容，更新已暂停，原有环境和工具都完好。\n\n请先完整备份再联系维护者迁移，千万别直接重置或卸载 App。';

  @override
  String get phoneRuntimeUpgradeManifest => '更新清单校验失败，已暂停更新，未改动原有环境。请核对安装包；如需反馈，可附日志 ZIP。不要重置运行环境。';

  @override
  String get phoneRuntimeUpgradeInterrupted => '运行时升级中途断了，数据和恢复现场都在。请重新安装试试；还不行就导出诊断联系维护者，别重置或删恢复目录。';

  @override
  String get phoneRuntimeUpgradeSymlink => '检测到系统路径被自定义软链替换，已暂停更新以防出错，原环境完好。请先备份再联系维护者。';

  @override
  String get phoneRuntimeUpgradeRunning => '旧引擎或后台进程还在运行，更新尚未开始。请停止本机引擎，等它完全退出后再试。无需重置运行环境。';

  @override
  String get schemaDocumentationTitle => '字段说明';

  @override
  String get schemaDocumentationOverview => '概述';

  @override
  String get schemaDocumentationEach => '各项说明';

  @override
  String schemaDocumentationPosition(int position) {
    return '第 $position 项';
  }

  @override
  String schemaDocumentationOption(int option) {
    return '选项 $option';
  }

  @override
  String get searchApiKey => '联网搜索 API Key';

  @override
  String get searchNeedsLocal => '连接本机时可用';

  @override
  String get searchNeedsPhoneControl => '开启手机操控后可用';

  @override
  String get searchNeedsNativeUi => '仅在原生界面中可用';

  @override
  String get searchNeedsEngineField => '需要当前主机支持';

  @override
  String get searchNeedsAnimations => '开启动画后可用';

  @override
  String get searchNeedsChat => '打开对话后可用';

  @override
  String get searchKwTheme => '外观,配色,颜色,主题色,强调色,图标';

  @override
  String get searchKwPerformance => '省电,流畅,卡顿,发热,轻量,完整';

  @override
  String get searchKwNotifications => '提醒,推送,横幅,消息,铃声';

  @override
  String get searchKwReplyPrefs => '偏好,关于我,自我介绍,回答风格,称呼,AGENTS.md';

  @override
  String get searchKwSharedLinks => '分享链接,链接,公开链接,分享';

  @override
  String get searchKwPhoneLocalOcr => 'OCR,文字识别,截图识字';

  @override
  String get searchKwPhone => '无障碍,操作手机,自动点击,代操作,点按';

  @override
  String get searchKwAppRules => '黑名单,禁止操作,逐步确认,应用名单,应用规则,白名单,旧版免确认';

  @override
  String get searchKwDnd => '免打扰,Shizuku,Sui,root,ADB,后台操作';

  @override
  String get searchKwEngine => '引擎,运行环境,启动,停止,重启,DSH';

  @override
  String get searchKwBackground => '后台保活,保活,后台,电池优化,自启动,被杀,杀后台,省电';

  @override
  String get searchKwSystemAccess => '权限一览,授权,悬浮窗,无障碍,后台弹出界面,文件访问,通知权限,受限制的设置,补开权限,系统授权,应用权限';

  @override
  String get searchKwDiagnostics => '日志,排障,诊断包,问题反馈,报错';

  @override
  String get searchKwModels => '模型渠道,渠道,供应商,换模型,OpenRouter,ChatGPT,Claude';

  @override
  String get searchKwEngineParams => '引擎设置,高级,参数,子代理,命令执行';

  @override
  String get searchKwSubagent => '子代理设置,递归,并发,子任务';

  @override
  String get searchKwAgentLoop => '循环,并行,工具调用';

  @override
  String get searchKwShell => '命令,超时,输出,终端,Shell';

  @override
  String get searchKwWebSearch => '搜索,上网,联网';

  @override
  String get searchKwGeneral => '通用,网页版设置';

  @override
  String get searchKwPluginInventory => '插件清单,已装插件';

  @override
  String get searchKwPlugins => '扩展,管理插件,已安装插件';

  @override
  String get searchKwAllFeatures => '功能,目录,所有功能';

  @override
  String get searchKwAccount => '账号,余额,充值,登录,退出登录,API Key,用量,DeepSeek';

  @override
  String get searchKwPermission => '权限,别问我,确认,审批,自动允许,只读,完全权限,自动执行命令,命令权限,文件权限';

  @override
  String get searchKwAgentPresets => '预设,模式,工作方式';

  @override
  String get searchKwUiMode => '原生,网页,网页模式,界面,切换界面';

  @override
  String get searchKwLanguage => '中文,英文,简体,English';

  @override
  String get searchKwPhoneFiles => '存储,文件,相册,下载,手机存储';

  @override
  String get searchKwVisualReplies => '图表,卡片,可视化,选项';

  @override
  String get searchKwTableTint => '表格,底色,表头,斑马纹,条纹,背景';

  @override
  String get searchKwFoldTurns => '收起,折叠,过程,步骤,完成后收起过程';

  @override
  String get searchKwWebPhoneLayout => '网页版手机布局,布局';

  @override
  String get searchKwShareConfig => '分享,导出配置,分享码,配置';

  @override
  String get searchKwOpenWeb => '网页版,网页,浏览器,官方网页版';

  @override
  String get searchKwSafeMode => '安全模式,恢复正常模式,排障,插件崩溃';

  @override
  String get searchKwVersion => '版本号,关于';

  @override
  String get searchKwUpdate => '更新,升级,新版本';

  @override
  String get searchKwUpdateAuto => '自动更新,检查更新';

  @override
  String get searchKwHelp => '帮助,教程,问 AI,怎么用,说明';

  @override
  String get searchKwLicenses => '许可证,开源,License';

  @override
  String get searchKwDarkMode => '深色,浅色,暗色,夜间,深色模式,跟随系统,外观';

  @override
  String get searchKwAccent => '颜色,主题色,强调色,壁纸,取色';

  @override
  String get searchKwTileStyle => '图标风格,磁贴';

  @override
  String get searchKwAppIcon => '启动图标,App 图标,图标';

  @override
  String get searchKwAnimations => '动画,动效,减少动画';

  @override
  String get searchKwFluidMotion => '灵动,弹性,回弹,光晕,丝滑';

  @override
  String get searchKwMotionDetails => '动效细节,扫光,乱序,工具栏';

  @override
  String get searchKwNotifyEnabled => '通知开关,关闭通知';

  @override
  String get searchKwNotifyDone => '完成提醒,回复完成';

  @override
  String get searchKwNotifyFailed => '出错提醒,失败';

  @override
  String get searchKwNotifyApproval => '审批提醒,确认提醒';

  @override
  String get searchKwNotifyQuestion => '提问提醒';

  @override
  String get searchKwNotifyLive => '灵动岛,实时活动,流体云,超级岛,原子岛,胶囊,状态栏进度,锁屏进度';

  @override
  String get searchKwNotifySystem => '声音,横幅,锁屏,系统通知';

  @override
  String get searchKwPhoneConfirm => '确认方式,免确认,无需再确认,关键操作前确认,按任务确认,始终免确认';

  @override
  String get searchKwPhoneAutoCollapse => '悬浮条,收起,悬浮球';

  @override
  String get searchKwPhoneEdgeGlow => '边缘光,光效,流光,特效,边框';

  @override
  String get searchKwPhoneSystemIsland => '灵动岛,超级岛,流体云,胶囊,实时活动,悬浮条';

  @override
  String get searchKwPhoneReturn => '返回,完成后返回';

  @override
  String get searchKwPhoneBackgroundGuide => '后台确认,返回 App';

  @override
  String get searchKwAutoStart => '自动启动,开机启动,自启';

  @override
  String get searchKwAutoSafe => '安全模式,自动安全模式';

  @override
  String get searchKwEngineReset => '重置,清空,恢复';

  @override
  String get searchKwEngineUninstall => '卸载,删除运行环境,释放空间';

  @override
  String get searchKwWorkspaceRecovery => '工作区,索引,救援,对话打不开,对话不见了,恢复对话';

  @override
  String get searchKwWorkspaceShare => '工作区共享,SAF,文件夹,MT管理器,目录共享,外部访问,workspace';

  @override
  String get searchKwRootMaintenance => '根目录,维护模式,rootfs,修库,libc,SAF,抢修,锁定启动';

  @override
  String get searchKwOpenDocumentsUi => '文件管理器,挂载,SAF,Material Files,MT管理器,查看目录';

  @override
  String get searchKwAddProvider => '添加模型,新渠道,自定义模型,Base URL';

  @override
  String get searchKwSubagentDepth => '递归深度,层数';

  @override
  String get searchKwParallelCalls => '并行,同时调用';

  @override
  String get searchKwCommandTimeout => '超时,命令超时,时间限制';

  @override
  String get searchKwWebSearchKey => '搜索 Key,联网 Key,搜索密钥';

  @override
  String get searchKwPermissionCurrent => '本对话都允许,这个对话,当前权限';

  @override
  String get searchKwPermissionDefault => '默认权限,只读,工作区内修改,完全权限,自动执行命令,别问我';

  @override
  String get searchSettingsHint => '搜索设置';

  @override
  String get searchSuggestDark => '深色模式';

  @override
  String get searchSuggestBackground => '后台运行';

  @override
  String get searchSuggestPermission => '权限';

  @override
  String get searchCommon => '常用';

  @override
  String get searchRecent => '最近';

  @override
  String get searchFeatures => '功能';

  @override
  String get searchNoResults => '未找到相关设置';

  @override
  String searchAskAi(String query) {
    return '问 AI：「$query」';
  }

  @override
  String get searchKwPersonalization => '个性化,偏好,风格,习惯';

  @override
  String get searchKwInterface => '界面,原生,网页,网页模式,网页版,通用设置,快捷入口,触感,音效';

  @override
  String get searchKwPrivacy => '隐私,数据,分享';

  @override
  String get searchKwAbout => '关于,版本,更新,许可,dsh-go';

  @override
  String get searchKwPhoneConfirmEntry => '确认方式,手机操控,免确认';

  @override
  String get searchKwWebCodingView => '代码视图,工作视图,网页版';

  @override
  String get searchKwWebCollapse => '工作步骤,收起,折叠,网页版';

  @override
  String get searchKwWebBusySend => '发送,排队,插话,AI 工作时';

  @override
  String get searchKwPluginsMarket => '市场,安装插件,获取插件';

  @override
  String get searchKwQuickPanel => '左滑,快捷入口,手势,滑动,目录,自定义目录,快捷,常用入口';

  @override
  String get selfUpdateTransport => '安装方式';

  @override
  String get selfUpdateSystem => '系统安装（默认）';

  @override
  String get selfUpdateShizuku => 'Shizuku';

  @override
  String get selfUpdateAdb => '本机 ADB';

  @override
  String get selfUpdateSecurityNote => '所有方式都要通过签名和系统安全检查。不使用 root，失败后也不会自动切换方式。';

  @override
  String get selfUpdateNativeConfirm => '只安装校验通过的 DSH Go 更新。授权后仍需在系统弹窗里确认安装，不用打开手机操控。';

  @override
  String get selfUpdateAuthorize => '授权 Shizuku 安装更新';

  @override
  String get selfUpdateRefresh => '重新检查连接';

  @override
  String selfUpdateShizukuStatus(String status) {
    return 'Shizuku：$status';
  }

  @override
  String get selfUpdateReady => '已授权';

  @override
  String get selfUpdatePermissionRequired => '请先安装、启动并授权 Shizuku';

  @override
  String get selfUpdateUnsupportedIdentity => '请用 Shizuku 的无线调试或 ADB 模式启动。不支持 root 模式（仅支持 shell，UID 2000）。';

  @override
  String get selfUpdateAdbHint => '只有点击安装才会连接已配对的本机无线调试。不用开手机操控或 AI Shell，配对码和端口不会保存或写入日志。';

  @override
  String get selfUpdatePairing => '打开 Android Shell 配对引导';

  @override
  String get selfUpdateAdbPaired => '本机 ADB 已配对';

  @override
  String get selfUpdateAdbNotPaired => '本机 ADB 尚未配对';

  @override
  String get selfUpdatePendingTitle => '正在核实安装结果';

  @override
  String get selfUpdatePendingMessage => '系统可能还在安装。先查看系统提示，再点「检查安装结果」。App 不会自动重试或切换方式。';

  @override
  String get selfUpdateUnknownTitle => '安装结果未知';

  @override
  String get selfUpdateUnknownMessage => '还不能确定是否安装成功。先检查安装结果，不要重复安装。';

  @override
  String get selfUpdateReadResult => '检查安装结果';

  @override
  String get selfUpdateVerifiedTitle => '已核实当前安装版本';

  @override
  String selfUpdateVerifiedVersion(String version, int code) {
    return '已确认手机安装的是 $version（构建 $code）。';
  }

  @override
  String get selfUpdateFailedTitle => '安装未完成';

  @override
  String get selfUpdateFailedMessage => '先看系统提示和下面的错误码，再手动选择一种安装方式重试。';

  @override
  String selfUpdateErrorCode(String code) {
    return '错误码：$code';
  }

  @override
  String get selfUpdateEndWaiting => '结束本次等待';

  @override
  String get selfUpdateEndWaitingNote => '请先确认系统已停止安装。结束等待只清除 App 的等待记录，不会取消系统安装；重试仍需系统确认。';

  @override
  String get shellDeletePermanently => '永久删除';

  @override
  String get shellDeleteNoUndo => '永久删除无法撤销，归档后仍可恢复';

  @override
  String get shellDeleteChecking => '正在检查主机是否支持永久删除…';

  @override
  String get shellDeleteUnsupported => '当前主机不支持永久删除。你仍可归档对话。';

  @override
  String get shellDeleteUnavailable => '暂时无法永久删除。请重新连接或更新主机后重试，对话尚未归档。';

  @override
  String shellDeleteChatConfirmation(String title) {
    return '永久删除「$title」？';
  }

  @override
  String shellDeleteChatsConfirmation(int count) {
    return '永久删除 $count 个对话？';
  }

  @override
  String get shellDeleteWarning =>
      '所选对话及其子代理对话将永久删除，无法恢复。正在运行或关联定时任务的对话无法删除。\n\n工作目录、文件、分叉对话和共享附件都会保留。云端分享也会保留，如需取消分享，请单独删除。';

  @override
  String get shellDeleteOwnerChanged => '主机或连接已更改。请取消后重新确认删除。';

  @override
  String get shellDeletingChats => '正在删除对话…';

  @override
  String shellChatsDeleted(int count) {
    return '已永久删除 $count 个对话';
  }

  @override
  String shellDeletePartial(int deleted, int failed) {
    return '已删除 $deleted 个，失败 $failed 个';
  }

  @override
  String get shellDeleteRunning => '请先停止当前对话中正在运行的任务和定时任务，再重试。';

  @override
  String get shellDeleteRelated => '此对话仍有关联的定时任务，无法删除。请先移除定时任务。';

  @override
  String get shellDeleteWriterHeld => '其他进程正在使用此对话。请关闭相关进程后重试。';

  @override
  String get shellDeleteNotFound => '主机上未找到此对话，请刷新列表。';

  @override
  String get shellDeleteConnectionLost => '连接已断开，无法确认删除结果。请刷新对话列表。';

  @override
  String get shellDeleteArchivePending => '正在归档此对话。请等待归档完成或撤销归档后再删除。';

  @override
  String get shellDeleteInventoryChanged => '对话列表已更新，请刷新后重新选择。';

  @override
  String get shellDeleteProtocolError => '无法确认删除结果，请刷新对话列表查看。';

  @override
  String get shellDeleteNotAttempted => '尚未执行删除。请核对对话列表后重试。';

  @override
  String get shellDeleteFailed => '主机未返回删除结果。请先刷新列表，确认后再决定是否重试。';

  @override
  String get setupAppearanceTitle => '选择外观';

  @override
  String get setupAppearanceMessage => '稍后可在设置中更改';

  @override
  String get setupLightMode => '轻量模式';

  @override
  String get setupLocalMessage => '安装期间可继续设置外观和应用权限。';

  @override
  String get setupLocalInstall => '开始安装';

  @override
  String get setupRuntimeMissing => '此安装包未提供可用的本机运行环境。请检查版本是否与设备匹配。';

  @override
  String get shellApiKeyPrefixWarning => 'DeepSeek API Key 通常以 sk- 开头，请检查输入是否正确。';

  @override
  String get shellApiKeyIncompleteWarning => 'API Key 可能不完整，请重新复制并粘贴。';

  @override
  String get shellBrowserUrlCopied => '无法打开浏览器，已复制网址';

  @override
  String get shellSaveTryAgain => '保存失败，请重试';

  @override
  String get shellApiKeyUpdated => 'API Key 已更新';

  @override
  String get shellReplaceApiKey => '更换 API Key';

  @override
  String get shellEnterApiKey => '输入 API Key';

  @override
  String get shellApiKeyBilling => 'DeepSeek 开放平台按实际用量收费';

  @override
  String get shellSaving => '正在保存';

  @override
  String get shellSaveContinue => '保存并继续';

  @override
  String get shellSetUpLater => '稍后设置';

  @override
  String get shellClearField => '清空';

  @override
  String get shellShow => '显示';

  @override
  String get shellApiKeyEncrypted => '加密保存在本机';

  @override
  String get shellGetApiKey => '获取 API Key';

  @override
  String get shellConnectDeepSeek => '连接 DeepSeek';

  @override
  String get shellConnectDeepSeekMessage => '登录 DeepSeek 账号即可开始对话，无需填写 API Key。';

  @override
  String get shellAccountSignInUnsupported => '当前引擎不支持账号登录，请使用 API Key。';

  @override
  String get shellSignInDeepSeek => '用 DeepSeek 账号登录';

  @override
  String get shellUseApiKey => '使用 API Key';

  @override
  String get shellOtherProviders => '其他模型渠道';

  @override
  String shellOnboardingStep(int step, int steps) {
    return '第 $step 步，共 $steps 步';
  }

  @override
  String get shellRuntimeUpdating => '正在更新运行环境';

  @override
  String get shellRuntimePreparing => '正在准备运行环境';

  @override
  String get shellRuntimeReady => '准备就绪';

  @override
  String get shellRuntimeIncomplete => '安装未完成';

  @override
  String get shellRuntimeFilesKept => '更新时会保留对话和文件';

  @override
  String get shellRuntimeFirstSetup => '首次安装约需 1–2 分钟';

  @override
  String get shellRuntimeContinuing => '即将进入下一步';

  @override
  String get shellRuntimeRestoreFailed => '无法恢复原有数据。请先重试，放弃这些数据可能导致内容丢失。';

  @override
  String get shellRuntimeExtractFailed => '解压安装包失败';

  @override
  String get shellInstallLogs => '安装日志';

  @override
  String get shellRuntimeLocalOnly => '安装过程在本机完成';

  @override
  String get shellRuntimeContinueWithoutKept => '放弃保留的数据并继续安装';

  @override
  String get shellRuntimeAlmostDone => '即将完成';

  @override
  String shellRuntimeSecondsRemaining(int count) {
    return '约 $count 秒';
  }

  @override
  String shellRuntimeMinutesRemaining(int count) {
    return '约 $count 分钟';
  }

  @override
  String get shellEngineLogs => '引擎日志';

  @override
  String get shellWelcomeMessage => '在手机上使用\nDeepSeek 智能体';

  @override
  String get shellGetStarted => '开始';

  @override
  String get shellOfficialChannelsTitle => '下载 Android 社区版';

  @override
  String get shellOfficialChannelsMessage => '你正在使用由社区维护的 Android 版，并非原版 DSH Go。如需更新，请从下方仓库下载对应版本。';

  @override
  String get shellOfficialDownloadSection => '下载地址';

  @override
  String get shellOfficialGithubRepo => 'GitHub 仓库';

  @override
  String get shellOfficialChannelsContinue => '我已了解，继续';

  @override
  String get shellUsagePrivacyNotice => '使用与隐私说明';

  @override
  String get shellUsageTermsTitle => '开源许可与使用';

  @override
  String get shellUsageTermsBody => 'DSH Go 是基于 DeepSeek Harness 开发的非官方开源应用，采用 AGPL-3.0 许可。模型和插件各有自己的使用条款。';

  @override
  String get shellUsageDisclaimerTitle => '风险提示与免责声明';

  @override
  String get shellUsageDisclaimerBody =>
      'AI 可能出错。请只授予必要的权限，并在 AI 执行命令、修改文件或操作手机前核对关键步骤。在法律允许的范围内，本软件按现状提供，不影响你依法享有的权利。';

  @override
  String get shellUsagePrivacyTitle => '隐私说明';

  @override
  String get shellUsagePrivacyBody =>
      '引擎在手机上运行，但云端模型和第三方插件仍可能将数据发送给各自的服务商。开启读屏后，当前模型也可能收到屏幕内容。\n\n此版本不发送 DSH Go 使用统计。内置引擎向 DeepSeek 请求模型回复时，不额外附带对话日志。';

  @override
  String get shellUsagePrivacyAndroid => '手机操控使用 Google ML Kit 识别屏幕文字。该组件可能单独向 Google 发送使用统计。';

  @override
  String get shellSearchChats => '搜索对话';

  @override
  String get shellCollapseChatList => '收起对话列表';

  @override
  String get shellExpandChatList => '展开对话列表';

  @override
  String get shellChatList => '对话列表';

  @override
  String get shellChatDetails => '对话详情';

  @override
  String get shellCollapseDetails => '收起详情';

  @override
  String get shellExpand => '展开';

  @override
  String get shellUndo => '撤销';

  @override
  String shellFolderDeleted(String name) {
    return '已删除「$name」';
  }

  @override
  String shellMovedToFolder(String name) {
    return '已移到「$name」';
  }

  @override
  String get shellMovedOutOfFolder => '已移出文件夹';

  @override
  String get shellUnpinFailed => '取消置顶失败，请稍后重试';

  @override
  String get shellPinFailed => '置顶失败，请稍后重试';

  @override
  String shellChatsUnpinned(int count) {
    return '已取消置顶 $count 个对话';
  }

  @override
  String shellChatsPinned(int count) {
    return '已置顶 $count 个对话';
  }

  @override
  String get shellArchiveFailed => '归档失败，请稍后重试';

  @override
  String shellChatsStoppedArchived(int count) {
    return '已停止并归档 $count 个对话';
  }

  @override
  String shellChatsArchived(int count) {
    return '已归档 $count 个对话';
  }

  @override
  String shellFilterLabel(String label) {
    return '筛选：$label';
  }

  @override
  String get shellFolders => '文件夹';

  @override
  String get shellNoRunningChats => '没有运行中的对话';

  @override
  String get shellNoPendingChats => '没有待确认的对话';

  @override
  String get shellNoUnreadChats => '没有未读对话';

  @override
  String get shellNoChatsYet => '还没有对话';

  @override
  String shellFolderLabel(String name) {
    return '文件夹「$name」';
  }

  @override
  String shellFolderChatCount(String name, int count) {
    return '文件夹「$name」，$count 个对话';
  }

  @override
  String get shellSort => '排序';

  @override
  String get shellRecentActivity => '最近活动';

  @override
  String get shellCreatedTime => '创建时间';

  @override
  String get shellNewFolder => '新建文件夹';

  @override
  String get shellManageFolders => '管理文件夹';

  @override
  String get shellMultiSelect => '多选';

  @override
  String get shellFolderNameExists => '已有同名文件夹';

  @override
  String get shellEditFolder => '编辑文件夹';

  @override
  String get shellFolderMark => '标记';

  @override
  String shellFolderColor(int number) {
    return '颜色 $number';
  }

  @override
  String get shellMoveToFolder => '移到文件夹';

  @override
  String get shellMoveOutOfFolder => '移出文件夹';

  @override
  String get shellDeleteFolder => '删除文件夹';

  @override
  String get shellDragToReorder => '拖动排序';

  @override
  String get shellSelectChats => '选择对话';

  @override
  String shellSelectedCount(int count) {
    return '已选 $count 个';
  }

  @override
  String get shellDeselectAll => '取消全选';

  @override
  String get shellSelectAll => '全选';

  @override
  String get shellUnpin => '取消置顶';

  @override
  String get shellArchive => '归档';

  @override
  String get shellCurrentlyRunning => '正在运行';

  @override
  String get shellUnread => '未读';

  @override
  String get shellPinned => '已置顶';

  @override
  String get shellEngineNotRunning => '引擎未运行';

  @override
  String shellHostNotConnected(String name) {
    return '尚未连接「$name」';
  }

  @override
  String get shellSearchAfterConnecting => '连接后才能搜索';

  @override
  String get shellChatsLoadFailed => '对话列表加载失败';

  @override
  String shellSearchHostChats(String name) {
    return '搜索「$name」上的对话';
  }

  @override
  String get shellSearchTitlesHint => '搜索对话标题，包括已归档的对话';

  @override
  String get shellSearchContentHint => '搜索标题和内容，包括已归档的对话';

  @override
  String get shellLoadingChatsEllipsis => '正在加载对话…';

  @override
  String get shellNoMatchingChats => '没有相关对话';

  @override
  String get shellSearchDifferentKeywords => '请更换关键词，或用空格分隔多个关键词';

  @override
  String get shellArchived => '已归档';

  @override
  String get shellRestoreBeforeOpening => '此对话已归档，恢复后即可打开。';

  @override
  String get shellRestoreAndOpen => '恢复并打开';

  @override
  String get shellRestoreFailed => '恢复失败，请稍后重试';

  @override
  String get shellSearchingMessages => '正在搜索消息内容…';

  @override
  String get shellHostTitleSearchOnly => '这台主机仅支持按标题搜索';

  @override
  String get shellContentSearchFailed => '无法搜索正文，仅显示标题匹配的对话';

  @override
  String get shellContentSearchLimit => '正文搜索仅显示最相关的 20 个对话';

  @override
  String get shellMoveToOtherFolder => '移到其他文件夹';

  @override
  String get shellArchiveStopsTurn => '当前这轮对话将停止';

  @override
  String get shellRenameFailed => '重命名失败，请稍后重试';

  @override
  String shellChatStoppedArchived(String title) {
    return '已停止并归档「$title」';
  }

  @override
  String shellChatArchived(String title) {
    return '已归档「$title」';
  }

  @override
  String get shellRenameChat => '重命名对话';

  @override
  String get shellChatTitle => '对话标题';

  @override
  String shellUnreadCount(int count) {
    return '$count 条未读';
  }

  @override
  String get shellLoadingChats => '正在加载对话';

  @override
  String get shellWorkspaceNoChats => '这里还没有对话';

  @override
  String get shellWorkspaceNewChatsHint => '新对话会自动归入此文件夹。已有对话不会移入，仍可在「全部对话」中查看。';

  @override
  String get shellNewChatsHint => '新对话会出现在这里';

  @override
  String get shellEngineStarting => '引擎正在启动';

  @override
  String get shellChatsAfterStarting => '引擎启动后将显示对话列表';

  @override
  String get shellStartEngine => '启动引擎';

  @override
  String get shellEngineStatusHint => '在「本机引擎」中查看状态';

  @override
  String shellHostUnreachable(String name) {
    return '无法连接「$name」';
  }

  @override
  String shellHostReconnecting(String name) {
    return '正在重新连接「$name」…';
  }

  @override
  String get shellRetryNow => '立即重试';

  @override
  String shellHostConnecting(String name) {
    return '正在连接「$name」…';
  }

  @override
  String get shellHostChatsAfterConnecting => '连接后将显示这台主机的对话';

  @override
  String shellCurrentHostLabel(String name, String view) {
    return '当前主机：$name，$view。切换主机';
  }

  @override
  String get shellAccentMist => '雾蓝';

  @override
  String get shellAccentDaiqing => '黛青';

  @override
  String get shellAccentDusk => '暮紫';

  @override
  String get shellAccentTurquoise => '松石';

  @override
  String get shellAccentAmber => '琥珀';

  @override
  String get shellAccentGraphite => '石墨';

  @override
  String get shellHideTurnFooter => '每轮对话的统计信息';

  @override
  String get shellHideTokenCount => 'token 数';

  @override
  String get shellHideReasoning => '思考过程';

  @override
  String get shellHideActivityStrip => '活动栏';

  @override
  String get shellHideWhaleTail => '鲸尾';

  @override
  String get shellHideTodoPill => '待办栏';

  @override
  String get shellHideGoalBar => '目标栏';

  @override
  String get shellToday => '今天';

  @override
  String get shellThisWeek => '本周';

  @override
  String get shellEarlier => '更早';

  @override
  String get shellSeatNative => '原生';

  @override
  String get shellSeatIsland => '内嵌网页';

  @override
  String get shellSeatWeb => '在网页版打开';

  @override
  String get shellPlugins => '插件';

  @override
  String get shellHeaderActions => '顶栏按钮';

  @override
  String get shellAllHidden => '全部隐藏';

  @override
  String shellSettingCount(int count) {
    return '$count 个';
  }

  @override
  String get shellQuickActions => '快捷按钮';

  @override
  String get shellSuggestionCards => '建议卡片';

  @override
  String shellSuggestionCardCount(int count) {
    return '$count 张';
  }

  @override
  String get shellDrawerGroups => '侧栏分组';

  @override
  String get shellDrawerSort => '侧栏排序';

  @override
  String get shellDrawerFilter => '侧栏筛选';

  @override
  String get shellPending => '待确认';

  @override
  String get shellAll => '全部';

  @override
  String get shellDensity => '列表间距';

  @override
  String get shellCompact => '紧凑';

  @override
  String get shellSpacious => '宽松';

  @override
  String get shellThemeMode => '外观模式';

  @override
  String get shellAccentColor => '强调色';

  @override
  String get shellConfigured => '已设置';

  @override
  String get shellShortcuts => '快捷键';

  @override
  String get shellConfigFileTooLarge => '文件超过 64 KiB';

  @override
  String get shellConfigRootNotObject => '顶层必须是 JSON 对象';

  @override
  String get shellConfigVersionMissing => '缺少 version';

  @override
  String get shellConfigVersionNotInt => 'version 必须是整数';

  @override
  String get shellConfigVersionTooLow => 'version 必须大于或等于 1';

  @override
  String shellConfigVersionTooHigh(int version) {
    return '请更新应用后再使用版本 $version';
  }

  @override
  String get shellConfigNotObject => '必须是对象';

  @override
  String get shellConfigNotArray => '必须是数组';

  @override
  String get shellConfigNotString => '必须是字符串';

  @override
  String get shellConfigNotBool => '必须是 true 或 false';

  @override
  String get shellConfigEmpty => '不能为空';

  @override
  String get shellConfigUnknownKey => '未知字段，已忽略';

  @override
  String get shellConfigDuplicateKey => '键重复，仅保留最后一个值';

  @override
  String get shellConfigDuplicateItem => '内容重复，已忽略';

  @override
  String shellConfigMissing(String key) {
    return '缺少 $key';
  }

  @override
  String shellConfigTruncated(int count) {
    return '超过 $count 个字，已截断';
  }

  @override
  String shellConfigTooLong(int count) {
    return '超过 $count 个字';
  }

  @override
  String shellConfigTooMany(int count) {
    return '最多支持 $count 个，已忽略多余的项';
  }

  @override
  String get shellConfigValueNoun => '值';

  @override
  String shellConfigUnsupportedValue(String noun, String value) {
    return '不支持的$noun「$value」';
  }

  @override
  String get shellConfigHeaderItem => '请填写按钮 id 或对象';

  @override
  String get shellConfigHeaderId => 'id 只能包含字母、数字和短横线，且须以小写字母开头';

  @override
  String get shellConfigIdTaken => 'id 重复';

  @override
  String get shellConfigCommandSlash => '已移除命令名开头的 /';

  @override
  String get shellConfigCommandName => '命令名只能用字母、数字和 : . _ -';

  @override
  String get shellConfigNoNewline => '不能换行';

  @override
  String get shellConfigHttpsOnly => '仅支持 HTTPS 链接';

  @override
  String get shellConfigBadUrl => '链接格式不正确';

  @override
  String get shellConfigAccentFormat => '请按 #RRGGBB 格式填写颜色';

  @override
  String get shellConfigAccentBoth => '不能与 accentPreset 同时设置，已采用 accentPreset';

  @override
  String get shellConfigKeysFormat => '快捷键格式不正确，请按 ctrl+k 的格式填写';

  @override
  String get shellConfigSystemKey => '不能用系统键';

  @override
  String get shellConfigNeedModifier => '快捷键必须包含 ctrl 或 alt';

  @override
  String get shellConfigReservedKey => '被系统或输入法占用';

  @override
  String shellConfigDuplicateShortcut(String pointer) {
    return '和 $pointer 重复';
  }

  @override
  String get shellConfigSlotName => 'slot 名称格式不正确';

  @override
  String get shellConfigUnknownSlot => '当前 DSH 不支持此 slot，已保留配置';

  @override
  String get shellConfigUnseatableSlot => '此位置不支持插件';

  @override
  String get shellConfigPackageName => '包名格式不正确';

  @override
  String get shellConfigActionNoun => '动作';

  @override
  String get shellConfigPageNoun => '页面';

  @override
  String get shellConfigButtonNoun => '按钮';

  @override
  String get shellConfigIconNoun => '图标';

  @override
  String get shellConfigNotTextFile => '不是文本文件';

  @override
  String shellJsonPosition(int line, int column, String reason) {
    return '第 $line 行第 $column 列：$reason';
  }

  @override
  String get shellJsonEmptyFile => '文件内容为空';

  @override
  String get shellJsonExtraContent => '末尾有多余内容';

  @override
  String get shellJsonIncompleteFile => '文件不完整';

  @override
  String get shellJsonCommentsUnsupported => '不支持注释';

  @override
  String get shellJsonDoubleQuotes => '请用双引号括起字符串';

  @override
  String get shellJsonMissingValue => '缺少值';

  @override
  String shellJsonUnknownContent(String value) {
    return '无法识别的内容「$value」';
  }

  @override
  String get shellJsonTooDeep => '嵌套层级过多';

  @override
  String get shellJsonExtraComma => '多余的逗号';

  @override
  String get shellJsonQuotedKey => '请用双引号括起键名';

  @override
  String get shellJsonExpectedKey => '缺少键名';

  @override
  String get shellJsonMissingColon => '键后面缺少冒号';

  @override
  String get shellJsonMissingComma => '缺少逗号';

  @override
  String shellJsonUnexpectedContent(String value) {
    return '此处不应出现「$value」';
  }

  @override
  String get shellJsonUnterminatedString => '字符串缺少结束引号';

  @override
  String get shellJsonBadEscape => '字符串中的转义字符无效';

  @override
  String get shellJsonStringNewline => '字符串中不能直接换行';

  @override
  String get shellJsonControlCharacter => '字符串中含有控制字符';

  @override
  String get shellJsonBadNumber => '数字格式不正确';

  @override
  String shellSkillInstallPrompt(String skill) {
    return '请在这台主机上安装 DSH Go 的界面技能 $skill：';
  }

  @override
  String shellSkillInstallDirectory(String skill) {
    return '1. 目标目录是 `\$DSH_HOME/skills/$skill/`（没有设置 DSH_HOME 时是 `~/.dsh/skills/$skill/`），不存在就先建。';
  }

  @override
  String get shellSkillInstallFiles => '2. 把下面每个文件按给出的相对路径原样写进去，内容一个字都不要改。';

  @override
  String get shellSkillInstallConfirm => '4. 告诉我装好了。';

  @override
  String shellSkillInstallFile(String path) {
    return '文件 `$path`：';
  }

  @override
  String get shellFromUiJson => '来自 ui.json';

  @override
  String get shellViewSource => '查看来源';

  @override
  String get shellSourcePosition => '位置';

  @override
  String get shellRestoreDefaults => '恢复默认';

  @override
  String get shellConfigNotApplied => '未生效';

  @override
  String shellConfigDroppedCount(int count) {
    return '$count 处未生效';
  }

  @override
  String shellConfigAppliedCount(int count) {
    return '已应用 $count 项';
  }

  @override
  String get shellInterfaceConfig => '界面配置';

  @override
  String get shellInstallInterfaceSkill => '安装界面技能';

  @override
  String get shellInstallInterfaceSkillMessage => '安装后，可以在对话中告诉 AI 你想怎样调整界面。';

  @override
  String get shellNoUiJson => '未找到 ui.json';

  @override
  String get shellConfigUsingPrevious => '未生效，沿用上次配置';

  @override
  String get shellConfigDroppedHeading => '未生效';

  @override
  String get shellConfigNotesHeading => '提示';

  @override
  String get shellConfigAppliedHeading => '已应用';

  @override
  String shellConfigValueOptions(String noun, String value, String options) {
    return '不支持的$noun「$value」，可选：$options';
  }

  @override
  String get shellListSeparator => '、';

  @override
  String shellSkillInstallCheck(String command) {
    return '3. 写完运行 $command，能运行就说明装好了（提示还没有 ui.json 是正常的）。';
  }

  @override
  String get shellSemanticsSeparator => '，';

  @override
  String shellChatsArchivedPartial(int count, int failed) {
    return '已归档 $count 个对话，$failed 个归档失败';
  }

  @override
  String get shellPanelOverview => '信息';

  @override
  String get shellPanelWorkspace => '工作区';

  @override
  String get shellPanelModel => '模型';

  @override
  String get shellPanelHost => '主机';

  @override
  String get shellPanelOpenFull => '打开完整页面';

  @override
  String get shellPanelNoPlugins => '此对话暂无插件面板';

  @override
  String shellPanelTokensUsed(String tokens) {
    return '已用 $tokens tokens';
  }

  @override
  String shellPanelMore(int count) {
    return '还有 $count 个';
  }

  @override
  String shellPanelTodosLeft(int count) {
    return '还有 $count 项待办';
  }

  @override
  String get shellQuickPanel => '快捷入口';

  @override
  String shellQuickPanelHint(String path) {
    return '在「$path」中调整';
  }

  @override
  String get autoResumeTitle => '恢复中断的对话';

  @override
  String autoResumeWaiting(int count) {
    return '主机重启，$count 个对话中断';
  }

  @override
  String get autoResumeWaitingBody => '恢复后，DSH 会从中断处继续执行任务。';

  @override
  String autoResumeMoving(int count) {
    return '正在恢复 $count 个对话';
  }

  @override
  String get autoResumeMovingBody => '恢复结果会显示在这里。';

  @override
  String get autoResumeSettled => '对话恢复已结束';

  @override
  String autoResumeSettledBody(int resumed, int failed) {
    return '已恢复 $resumed 个，$failed 个恢复失败';
  }

  @override
  String get autoResumeAll => '全部恢复';

  @override
  String get autoResumeDetails => '查看详情';

  @override
  String get autoResumeClear => '知道了';

  @override
  String get autoResumeFailed => '请求发送失败，请重试';

  @override
  String get autoResumeNothing => '暂无需要恢复的对话';

  @override
  String autoResumeSheetHint(int limit) {
    return '选择要恢复的对话，每次最多 $limit 个。未选中的对话不会继续执行。';
  }

  @override
  String get autoResumeSheetSettled => '查看主机重启后各个对话的恢复结果。';

  @override
  String get autoResumeGroupWaiting => '待选择';

  @override
  String get autoResumeGroupNow => '本次重启';

  @override
  String get autoResumeGroupEarlier => '之前的记录';

  @override
  String get autoResumeLetGo => '全部跳过';

  @override
  String autoResumeChosen(int count) {
    return '恢复 $count 个对话';
  }

  @override
  String get autoResumeQueued => '排队中';

  @override
  String get autoResumeResuming => '正在恢复';

  @override
  String get autoResumeResumed => '已恢复';

  @override
  String get autoResumeUnflushed => '已恢复，最后一部分输出可能未保存';

  @override
  String get autoResumeFailedItem => '恢复失败';

  @override
  String get autoResumeUntitled => '未命名对话';

  @override
  String get hubStartPage => '起始页';

  @override
  String get hubChatSuggestions => '聊天建议';

  @override
  String get hubChatSuggestionsHint => '在起始页显示对话建议';

  @override
  String get searchKwChatSuggestions => '起始页,空白页,新对话,聊天建议,建议卡片';

  @override
  String get phoneStartupFailureStopping => '启动失败，正在停止';

  @override
  String phoneStartupFailureStoppingDetail(String reason) {
    return '启动失败，正在停止。$reason';
  }

  @override
  String get phoneStartupTokenTimeout => '等待引擎启动超过 180 秒。请在本机引擎页查看日志。';

  @override
  String get phoneStartupPortNotReady => '引擎已报告启动，但本机服务还不能连接。请查看引擎日志。';

  @override
  String get stateDiagnosticsSubject => 'DSH Go 诊断包';

  @override
  String get stateStoragePermission => '没有存储权限，存不进「下载」';

  @override
  String get stateDiagnosticsStorageFull => '存储空间不足，无法生成日志 ZIP。请腾出空间后重试。';

  @override
  String get stateDiagnosticsExportFailed => '无法导出日志 ZIP，请重试。';

  @override
  String get stateBrowserOpenFailed => '无法打开浏览器';

  @override
  String get stateFileOpenFailed => '无法打开这个文件';

  @override
  String get stateLinkOpenFailed => '无法打开这个链接';

  @override
  String get stateAlertPublicDone => '有一轮完成了';

  @override
  String get stateAlertPublicFailed => '有一轮出错了';

  @override
  String get stateAlertPublicStopped => '有一轮停下了';

  @override
  String get stateAlertPublicApproval => '任务需要你确认后才能继续';

  @override
  String get stateAlertPublicQuestion => '有个问题等你回答';

  @override
  String get stateAlertTurnDone => '这一轮已完成';

  @override
  String get stateAlertOutputLimit => '已结束，达到单次输出长度上限';

  @override
  String get stateAlertTurnBlocked => '这一轮被拦截了';

  @override
  String get stateAlertEngineRestarted => '已中断，引擎重启过';

  @override
  String get stateAlertMissingKey => '出错了，还没有配置密钥';

  @override
  String get stateAlertTurnFailed => '这一轮出错了';

  @override
  String get stateRunCommand => '运行命令';

  @override
  String get stateWriteFile => '写入文件';

  @override
  String get stateEditFile => '修改文件';

  @override
  String get stateOpenPage => '打开网页';

  @override
  String get stateWebSearch => '联网搜索';

  @override
  String get stateAlertQuestion => '问你一个问题';

  @override
  String get statePhoneNotReady => '手机操控模块未就绪';

  @override
  String get stateBackgroundRestricted => '后台联网被系统限制';

  @override
  String get stateBackgroundFinish => '让对话在后台也能跑完';

  @override
  String get stateDeepSeekAccount => 'DeepSeek 账号';

  @override
  String get stateAccountUnreachable => '连不上 DeepSeek';

  @override
  String get stateAccountUnavailable => 'DeepSeek 暂时无法登录';

  @override
  String get stateSignInIncomplete => '登录没有完成';

  @override
  String get stateSignInTimeout => '登录超时';

  @override
  String get stateSignInSaveFailed => '无法保存登录信息，请重试。';

  @override
  String get stateEngineNotReady => '引擎还没准备好';

  @override
  String get stateSignInInterrupted => '登录被中断';

  @override
  String get stateAccountUnsupported => '当前引擎不支持账号登录';

  @override
  String get stateCheckPhoneNetwork => '检查手机网络后重试';

  @override
  String get stateServiceUnavailableRetry => '服务暂时不可用，稍后重试';

  @override
  String get stateAuthorizationFailed => '授权没有成功，重新登录';

  @override
  String get stateAuthorizationExpired => '授权页面已失效，重新登录';

  @override
  String get stateRestartEngineRetry => '在「引擎」页重启后重试';

  @override
  String get stateEngineStartingRetry => '引擎正在启动，稍后再试';

  @override
  String get stateEngineDisconnectedSignIn => '引擎连接已断开，重新登录';

  @override
  String get stateUpdateRuntimeOrKey => '更新运行环境，或改用 API Key';

  @override
  String get stateEngineDisconnected => '引擎未连接';

  @override
  String get stateAgentError => '出错';

  @override
  String get stateNotRunning => '未运行';

  @override
  String get stateAgentOneShot => '一次性';

  @override
  String get stateAgentContinuable => '可继续';

  @override
  String get stateAgentExternal => '外部任务';

  @override
  String get stateSubagent => '子代理';

  @override
  String get stateParentChat => '上级对话';

  @override
  String get statePreparing => '准备中';

  @override
  String get stateIconMist => '雾蓝';

  @override
  String get stateIconNight => '夜幕';

  @override
  String get stateIconFrost => '霜白';

  @override
  String get stateIconInk => '墨';

  @override
  String get stateAppDisclaimer => '基于 DeepSeek Harness 构建，非 DeepSeek 官方应用';

  @override
  String get stateWallpaper => '壁纸';

  @override
  String get stateFileMissing => '找不到这个文件了，可能已被删除或移走';

  @override
  String get stateFileNoApp => '手机上没有能打开这类文件的应用';

  @override
  String get stateFileConnectionLimit => '文件太大，这个连接传不过来';

  @override
  String get stateFileReadUnsupported => '这个连接不支持读取文件';

  @override
  String get stateArtifactImage => '图片';

  @override
  String get stateArtifactDocument => '文档';

  @override
  String get stateArtifactSheet => '表格';

  @override
  String get stateArtifactSlides => '演示文稿';

  @override
  String get stateArtifactArchive => '压缩包';

  @override
  String get stateArtifactAudio => '音频';

  @override
  String get stateArtifactVideo => '视频';

  @override
  String get stateArtifactWeb => '网页';

  @override
  String get stateArtifactText => '文本';

  @override
  String get stateArtifactFile => '文件';

  @override
  String get statePrivateKeyTooLarge => '文件太大，不像是私钥';

  @override
  String get stateBotTeamBusy => '另一个 DSH 正在使用这个团队';

  @override
  String get stateBotOperationFailed => '无法完成操作，再试一次';

  @override
  String get stateBotMissing => '这台主机没有 DS Bot';

  @override
  String get stateHostAuthFailed => '无法通过主机的验证';

  @override
  String get stateUnexpectedError => '出了点问题';

  @override
  String get stateGroupChat => '群聊';

  @override
  String get stateBotNewMessage => 'Bot 有新消息';

  @override
  String get stateChatAgentBusy => 'AI 正忙，稍后再试';

  @override
  String get stateChatWriterHeld => '这个对话正在别处使用';

  @override
  String get stateChatModelUnavailable => '这个模型现在用不了';

  @override
  String get stateChatAttachmentInvalid => '这个附件发不了';

  @override
  String get stateChatForkUnavailable => '这里不能分叉';

  @override
  String get stateChatPresetBroken => '当前预设里有插件没加载成功';

  @override
  String get stateChatPresetMissing => '找不到当前预设';

  @override
  String stateChatPresetGone(String preset) {
    return '找不到预设「$preset」，提供它的插件可能已移除，或和当前引擎版本不兼容';
  }

  @override
  String get stateChatImagesTooLarge => '图片太大，少选几张再发';

  @override
  String get stateChatSyncInterrupted => '对话同步中断';

  @override
  String get stateChatSynchronizing => '正在同步对话';

  @override
  String get stateChatSyncRetry => '重新同步';

  @override
  String get stateChatSyncRequired => '对话尚未同步，请重新同步后再试';

  @override
  String get stateChatAutoApproveFailed => '自动允许失败';

  @override
  String get stateCommandMissing => '没有这个指令';

  @override
  String get stateCommandFailed => '指令没有执行';

  @override
  String get stateChatStopSteered => '未能停止当前回复，已将消息发送给仍在运行的任务。';

  @override
  String get stateChatTextOnlyModel => '模型未声明识图，已按文件发送。可换模型，或将其输入设为「文本和图片」';

  @override
  String get stateAttachmentUploadFailed => '附件上传失败';

  @override
  String get stateChatImageModelRequired => '模型未声明识图。请换模型，或将其输入设为「文本和图片」后再发';

  @override
  String get stateSendFailed => '发送失败';

  @override
  String get stateChatStopFailed => '无法停下，再试一次';

  @override
  String get stateChatTurnEnded => '这一轮已经结束，消息会作为新一轮发送';

  @override
  String get stateChatSteerFailed => '插话失败';

  @override
  String get stateChatUndoTooLate => '来不及了，AI 已经读到这条消息';

  @override
  String get stateChatUndoFailed => '撤回失败';

  @override
  String get stateChatApprovalFailed => '审批提交失败';

  @override
  String get stateChatAnswerFailed => '回答提交失败';

  @override
  String get stateChatModelSwitchFailed => '切换模型失败';

  @override
  String get stateChatHistoryFailed => '加载历史失败';

  @override
  String get stateChatBranchLastReply => '只能从已完成轮次的最后一条回复分叉';

  @override
  String get stateChatBranchFailed => '分叉失败';

  @override
  String get stateChatEarlierHistoryFailed => '读取更早的记录失败';

  @override
  String get stateChatNoEarlierHistory => '缺少这条消息之前的记录，无法继续此操作';

  @override
  String get stateCommandNewDescription => '开始一个新对话';

  @override
  String get stateModelLabel => '模型';

  @override
  String get stateCommandModelDescription => '切换模型与思考深度';

  @override
  String get stateCommandExportLabel => '导出日志';

  @override
  String get stateCommandExportDescription => '把这个对话的完整记录打包成 ZIP，分享或存到「下载」';

  @override
  String get stateAllFeatures => '全部功能';

  @override
  String get stateCommandFeaturesDescription => '官方网页版每项功能的入口';

  @override
  String get stateCompactLabel => '压缩';

  @override
  String get stateCommandCompactDescription => '压缩以上对话内容，腾出上下文';

  @override
  String get statePermissionLabel => '权限';

  @override
  String get stateCommandPermissionDescription => '切换权限预设（沙箱模式与审批策略）';

  @override
  String get stateCommandPermissionHint => '<预设名>';

  @override
  String get statePlanLabel => '计划';

  @override
  String get stateCommandPlanDescription => '进入或退出计划模式';

  @override
  String get stateGoalLabel => '目标';

  @override
  String get stateCommandGoalDescription => '设置或查看长期任务目标';

  @override
  String get stateFeedbackLabel => '反馈';

  @override
  String get stateCommandFeedbackDescription => '发送关于当前对话的反馈';

  @override
  String get stateCommandFeedbackHint => '<内容>';

  @override
  String get stateShareFileTooLarge => '有文件太大，未添加';

  @override
  String get stateShareFileUnreadable => '部分文件无法读取。';

  @override
  String get stateShareImagesOnly => '当前主机只能发送图片';

  @override
  String get stateComposerInserted => '已放进输入框';

  @override
  String get stateCordisPending => '待确认';

  @override
  String get stateCordisStarting => '启动中';

  @override
  String get stateCordisRunFailed => '运行失败';

  @override
  String get stateCordisNoApproval => '没有获得运行许可';

  @override
  String get stateCordisBackendFailed => '后台部分没能启动';

  @override
  String get stateCordisClientLoadFailed => '界面没能加载';

  @override
  String get stateCordisRenderFailed => '界面显示出错';

  @override
  String get stateCordisFailed => '无法运行';

  @override
  String get stateDrawerAll => '全部';

  @override
  String get stateDrawerUnread => '未读';

  @override
  String get stateDrawerToday => '今天';

  @override
  String get stateDrawerThisWeek => '本周';

  @override
  String get stateDrawerEarlier => '更早';

  @override
  String get stateEngineAuthFailed => '无法通过引擎的验证';

  @override
  String get stateChatMissing => '这个对话已经不在了';

  @override
  String get stateChatFormatUnsupported => '当前引擎不兼容此对话格式，请导出诊断包排查';

  @override
  String get stateEngineUnsupported => '当前引擎版本不支持';

  @override
  String get stateEngineServiceUnavailable => '引擎服务未就绪，请查看日志或导出诊断包';

  @override
  String get stateEngineOperationUnavailable => '引擎暂时无法执行此操作，请查看日志';

  @override
  String get stateSettingsRefreshed => '刚在别处改过，已刷新';

  @override
  String get stateCredentialFromEnvironment => '该 Key 由引擎启动环境提供，此处不可修改';

  @override
  String get stateSettingsFromFile => '由配置文件固定';

  @override
  String get stateSettingsInteger => '请填整数';

  @override
  String get stateSettingsInvalidFormat => '格式不对';

  @override
  String get stateSettingsReadOnly => '引擎设置是只读的';

  @override
  String get statePluginDisabled => '插件已停用';

  @override
  String get stateSettingsRestartRequired => '这一项要重启引擎才能改';

  @override
  String get stateSettingsInvalidValue => '值不合法';

  @override
  String get stateSettingsRejected => '引擎没有接受这个值';

  @override
  String get stateInventoryEnabled => '已启用';

  @override
  String get stateInventoryDisabled => '未启用';

  @override
  String get stateLoading => '加载中';

  @override
  String get stateInventoryWaiting => '等待依赖';

  @override
  String get stateInventoryConditional => '条件启用';

  @override
  String get stateBundleBuiltIn => 'DSH 内置';

  @override
  String get stateBundleHeadless => '无界面运行';

  @override
  String get stateConfigFile => '配置文件';

  @override
  String get stateGoalEmpty => '目标不能为空';

  @override
  String get stateGoalPauseFailed => '无法暂停';

  @override
  String get stateGoalResumeFailed => '无法恢复';

  @override
  String get stateGoalClearOffline => '引擎未连接，无法清除目标。';

  @override
  String get stateGoalClearFailed => '无法清除';

  @override
  String get stateGoalStale => '目标刚有变化，再试一次';

  @override
  String get stateGoalMissing => '目标已不在';

  @override
  String get stateGoalChatNotReady => '对话未就绪，稍后再试';

  @override
  String get stateGoalTurnsExhausted => '轮次已用完';

  @override
  String get stateGoalStateChanged => '目标状态已变化';

  @override
  String get stateSshHost => 'SSH 主机';

  @override
  String get stateMarketTooLarge => '插件目录太大，已停止下载';

  @override
  String get stateMarketUnreachable => '无法连上插件目录';

  @override
  String get stateMarketInsecure => '无法和插件目录建立安全连接';

  @override
  String get stateMarketTimeout => '插件目录加载超时';

  @override
  String get stateMarketInterrupted => '插件目录下载中断';

  @override
  String get stateRegistryDefault => '默认安装源';

  @override
  String get stateRegistryNpm => 'npm 官方源';

  @override
  String get stateRegistryMirror => 'npmmirror 镜像';

  @override
  String get statePluginIncompatible => '这个插件不支持当前的 DSH 版本。';

  @override
  String get statePluginInstallCancelled => '已取消安装';

  @override
  String get statePluginNoChanges => '没有改动任何东西';

  @override
  String get statePluginIncompatibleTitle => '和当前 DSH 不兼容';

  @override
  String get statePluginNetworkFailed => '网络连不上';

  @override
  String get statePluginSourceUnreachable => '连不上插件源码所在的网站';

  @override
  String get statePluginDownloadTimeout => '下载超时';

  @override
  String get statePluginRegistryUnavailable => '安装源暂时没有响应';

  @override
  String get statePluginPnpmMissing => '缺少 pnpm';

  @override
  String get statePluginPhonePnpmMissing => '这台手机缺少 pnpm';

  @override
  String get statePluginHostPnpmMissing => '这台主机缺少 pnpm';

  @override
  String get statePluginNotFound => '找不到这个插件';

  @override
  String get statePluginPackageMissing => '安装源里没有这个包';

  @override
  String get statePluginTooNew => '版本太新';

  @override
  String get statePluginWaitForRelease => '发布满 24 小时后才能安装';

  @override
  String get statePluginVersionMissing => '找不到这个版本';

  @override
  String get statePluginRegistryVersionMissing => '安装源里还没有这个版本';

  @override
  String get stateDeviceStorageFull => '设备存储空间不足';

  @override
  String get statePluginNoWritePermission => '没有写入权限';

  @override
  String get statePluginConfigReadOnly => '引擎配置目录不可写';

  @override
  String get statePluginIntegrityFailed => '插件文件校验失败，无法继续安装。';

  @override
  String get statePluginDownloadIncomplete => '下载的文件不完整';

  @override
  String get statePluginBuildScripts => '需要运行构建脚本';

  @override
  String get statePluginBuildApproval => '构建脚本等待允许';

  @override
  String get statePluginAlreadyInstalled => '已经装过了';

  @override
  String get statePluginUninstallFirst => '换版本需先卸载';

  @override
  String get statePluginInvalid => '这不是 DSH 插件';

  @override
  String get statePluginNoEntry => '这个包没有插件入口，已撤销安装';

  @override
  String get statePluginInUse => '插件正在被使用';

  @override
  String get statePluginHasDependents => '有其他插件依赖它';

  @override
  String get statePluginManagedElsewhere => '不能在这里修改';

  @override
  String get statePluginEngineManaged => '这个插件由引擎单独管理';

  @override
  String get statePluginAuthorizationExpired => '授权已过期';

  @override
  String get statePluginBuildChanged => '构建脚本已变化，需要重新安装';

  @override
  String get statePluginInvalidAddress => '安装地址无效';

  @override
  String get statePluginCatalogInvalidAddress => '插件目录的安装地址不正确';

  @override
  String get statePluginOperationIncomplete => '操作没有完成';

  @override
  String get statePluginRemoteForbidden => '这台主机不允许远程安装';

  @override
  String get statePluginRelayToggleOnly => '经中转连接只能开关插件';

  @override
  String get statePluginManagementUnsupported => '主机不支持插件管理';

  @override
  String get statePluginEngineUnsupported => '当前引擎不支持插件管理';

  @override
  String get statePluginResultMissing => '无法确认安装结果。请刷新插件列表，确认状态后再试。';

  @override
  String get statePluginResultPending => '正在等待引擎确认安装结果。';

  @override
  String get statePluginDisconnected => '连接断开了';

  @override
  String get statePluginQueued => '排队中';

  @override
  String get statePluginRemoving => '正在卸载旧版本';

  @override
  String get statePluginInstalling => '正在下载安装';

  @override
  String get statePluginApplying => '正在启用';

  @override
  String get statePluginCancelling => '正在取消';

  @override
  String get statePluginInstalledRestart => '已安装，重启后生效';

  @override
  String get statePluginInstallFailed => '安装失败';

  @override
  String get statePluginConnectFirst => '连接后可安装插件';

  @override
  String get stateProviderOpenAi => 'OpenAI 兼容';

  @override
  String get stateProviderAnthropic => 'Anthropic 兼容';

  @override
  String get stateProviderUrlRequired => '填写 Base URL';

  @override
  String get stateProviderUrlInvalid => '以 http:// 或 https:// 开头的完整地址';

  @override
  String get stateProviderUrlSuffix => '去掉 ? 或 # 之后的部分';

  @override
  String get stateProviderKeyRequired => '填写 API Key';

  @override
  String get stateProviderKeyOnly => '只粘贴 Key 本身，不带变量名';

  @override
  String get stateProviderKeyQuotes => '去掉两边的引号';

  @override
  String get stateProviderKeyInvalid => 'Key 含有无效字符';

  @override
  String get stateProviderModelRequired => '填写模型 ID';

  @override
  String get stateProviderModelSpaces => '模型 ID 不能有空格';

  @override
  String get stateProviderAlreadyAdded => '已经添加过';

  @override
  String get stateProviderConflict => '渠道刚被改过，返回后重试';

  @override
  String get stateProviderUnsupported => '当前引擎版本不支持这个操作';

  @override
  String get stateProviderKeyRejected => 'API Key 无效或没有权限';

  @override
  String get stateProviderModelsMissing => '未找到模型列表。请检查 Base URL，若服务不提供列表可手动添加';

  @override
  String get stateProviderRateLimited => '请求太频繁，稍后再试';

  @override
  String get stateProviderResponseTooLarge => '返回的内容过大';

  @override
  String get stateProviderUnreachable => '连不上这个地址，检查 Base URL 和网络';

  @override
  String get stateProviderModelsUnreadable => '没有读到模型列表，检查 Base URL';

  @override
  String get stateProviderManualModels => '这个协议不能获取模型，请手动添加';

  @override
  String get stateProviderConfigRejected => '引擎拒绝了这个配置，检查协议和模型';

  @override
  String get stateProviderOffline => '没有连上引擎';

  @override
  String get stateSafeStartupFailed => '启动失败';

  @override
  String get stateSafeCrashedEarly => '启动后很快崩溃';

  @override
  String get stateSafeCrashedLate => '运行中崩溃';

  @override
  String get stateSafeKilled => '被系统结束';

  @override
  String get stateSafeManualEntry => '我手动进入了安全模式';

  @override
  String get stateScheduleNotCreated => '对话结束了，但没有建成任务';

  @override
  String get stateScheduleChatFailed => '对话出错了';

  @override
  String get stateScheduleResultPending => '还没等到结果';

  @override
  String get statePlanPending => '计划待审';

  @override
  String get stateQuestionPending => '待回答';

  @override
  String get stateExportRelayUnsupported => '经中转连接暂不支持导出';

  @override
  String get stateExportChatMissing => '找不到这个对话了';

  @override
  String get stateExportFailed => '无法导出';

  @override
  String get stateSubscriptionUnsupported => '当前引擎不支持订阅登录';

  @override
  String get stateSubscriptionUnreachable => '连不上登录服务，检查网络后重试';

  @override
  String get stateSubscriptionSignInFailed => '无法完成登录，再试一次';

  @override
  String get stateSubscriptionTimeout => '请求超时，检查网络后重试';

  @override
  String get stateSubscriptionDisconnected => '和引擎的连接断开了，稍后重试';

  @override
  String get stateTerminalLimit => '终端数量已达上限';

  @override
  String get stateTerminalStartFailed => '无法启动终端';

  @override
  String get stateTerminalDisabledOnHost => '电脑关闭了远程终端。请在电脑 Remote 设置里开启「终端」后重试';

  @override
  String get stateTileDuotone => '扁平双色';

  @override
  String get stateTileGeometric => '极简几何';

  @override
  String get stateUiNative => '原生';

  @override
  String get stateDefaultWorkspace => '默认工作区';

  @override
  String stateDiagnosticsSaved(String where) {
    return '已存到 $where';
  }

  @override
  String get stateDownloadsPrefix => '下载/';

  @override
  String stateAlertCompletedReply(String reply) {
    return '已完成，$reply';
  }

  @override
  String stateAlertErrorDetail(String detail) {
    return '出错了，$detail';
  }

  @override
  String stateAlertUseTool(String name) {
    return '使用工具 $name';
  }

  @override
  String stateAlertApprovalAction(String action) {
    return '等你确认：$action';
  }

  @override
  String stateAlertApprovalReason(String action, String reason) {
    return '等你确认：$action，$reason';
  }

  @override
  String stateAlertQuestions(String question, int count) {
    return '问你：$question（共 $count 个）';
  }

  @override
  String stateAlertQuestionText(String question) {
    return '问你：$question';
  }

  @override
  String stateAttachmentEmpty(String name) {
    return '「$name」是空文件';
  }

  @override
  String stateAttachmentImageLimit(String name) {
    return '图片「$name」超过 20 MB';
  }

  @override
  String stateAttachmentFileLimit(String name) {
    return '文件「$name」超过 200 MB';
  }

  @override
  String get stateAttachmentTotalLimit => '附件总大小超过 400 MB';

  @override
  String stateBotFinished(String name) {
    return '$name 完成了工作';
  }

  @override
  String stateBotQuestion(String name, String text) {
    return '$name 问你：$text';
  }

  @override
  String stateBotApproval(String name, String text) {
    return '$name 等你批准：$text';
  }

  @override
  String get stateCommandPlanHint => '[off | 要求]';

  @override
  String get stateCommandGoalHint => '[目标 | clear | pause | resume]';

  @override
  String stateShareReadFailed(String name) {
    return '无法读取「$name」，请重试。';
  }

  @override
  String stateShareAttachmentLimit(int count) {
    return '每条消息最多 $count 个附件';
  }

  @override
  String stateShareNamedFileTooLarge(String name) {
    return '「$name」太大，未添加';
  }

  @override
  String stateShareTextTruncated(int count) {
    return '文字太长，只保留了前 $count 字';
  }

  @override
  String stateSettingsMinimum(String bound) {
    return '不能小于 $bound';
  }

  @override
  String stateSettingsMaximum(String bound) {
    return '不能大于 $bound';
  }

  @override
  String stateSettingsMultiple(String bound) {
    return '需是 $bound 的倍数';
  }

  @override
  String stateSettingsMinLength(int count) {
    return '至少 $count 个字符';
  }

  @override
  String stateSettingsMaxLength(int count) {
    return '最多 $count 个字符';
  }

  @override
  String stateEngineHttpRejected(int status) {
    return '引擎拒绝了请求（$status）';
  }

  @override
  String stateGoalActionOffline(String action) {
    return '无法执行「$action」：引擎未连接。';
  }

  @override
  String stateHostRemoteLabel(String name) {
    return '$name，远程';
  }

  @override
  String stateMarketHttpError(int status) {
    return '插件目录暂时打不开（HTTP $status）';
  }

  @override
  String statePluginRuntimeIncompatible(String version) {
    return '这个插件不支持当前的 DSH 版本（$version）。';
  }

  @override
  String statePluginRequiredVersion(String wanted, String current) {
    return '这个插件要求 DSH $wanted，当前是 $current。';
  }

  @override
  String get statePluginRegistryUnreachable => '无法连上安装源';

  @override
  String statePluginNamedRegistryUnreachable(String registry) {
    return '无法连上安装源（$registry）';
  }

  @override
  String statePluginBuildsPending(String builds) {
    return '等待允许：$builds';
  }

  @override
  String statePluginRegistryProgress(String registry, int attempt, int attempts) {
    return '改用「$registry」下载（第 $attempt/$attempts 个源）';
  }

  @override
  String stateProviderServiceUnavailable(int status) {
    return '服务暂时不可用（$status）';
  }

  @override
  String stateProviderServiceStatus(int status) {
    return '服务返回了 $status';
  }

  @override
  String stateProviderKeySaveFailed(String reason) {
    return '渠道已保存，Key 没有存上：$reason';
  }

  @override
  String stateSafeSuspectPlugins(String what, String plugins) {
    return '$what，可疑插件：$plugins';
  }

  @override
  String stateSafePreflightFailed(String what, String checks) {
    return '$what，启动检查没通过：$checks';
  }

  @override
  String get stateListSeparator => '、';

  @override
  String stateSafeRepairPrompt(String what) {
    return '我的 DSH 正常模式出了问题（$what）。请按「安全模式」说明排查原因，先用可逆的办法修好 web 配置，修完用 dsh-app-plugins trial 试启动验证，再告诉我改了什么。';
  }

  @override
  String stateScheduleCreatePrompt(String title, String rule, String args) {
    return '新建自动化任务「$title」：$rule。\n只调用一次 schedule_create，参数原样使用；现在不要执行任务内容。\n\n```json\n$args\n```';
  }

  @override
  String stateActionReason(String action, String reason) {
    return '$action：$reason';
  }

  @override
  String stateAlertPreviewRun(String value) {
    return '运行：$value';
  }

  @override
  String stateAlertPreviewWrite(String value) {
    return '写入：$value';
  }

  @override
  String stateAlertPreviewEdit(String value) {
    return '修改：$value';
  }

  @override
  String stateAlertPreviewOpen(String value) {
    return '打开：$value';
  }

  @override
  String stateAlertPreviewUse(String value) {
    return '使用工具：$value';
  }

  @override
  String get stateUiWeb => '网页';

  @override
  String statePluginRegistryProgressUnknown(String registry, int attempt) {
    return '改用「$registry」下载（第 $attempt 个源）';
  }

  @override
  String get stateProviderTokenCountInvalid => '填写数字，如 128K';

  @override
  String get appSlogan => '随时随刻，想go就Go！';

  @override
  String get statePasteEmpty => '剪贴板里没有可粘贴的文字';

  @override
  String get statePasteDenied => '未获粘贴权限，请再点一次「粘贴」';

  @override
  String get statePasteBusy => '粘贴弹窗还没关好，请先完成或取消再试';

  @override
  String get statePasteFailed => '读不到剪贴板，请重试或手动输入';

  @override
  String get systemActionsTitle => '系统操作';

  @override
  String get systemActionsSubtitle => '让 AI 帮你打开应用和系统页面，随时可以关';

  @override
  String get systemActionsReady => '已开启';

  @override
  String get systemActionsWaitingEngine => '已开启，等本机引擎启动';

  @override
  String get systemActionsOffScreen => '已开启，回到 DSH Go 才能用';

  @override
  String get systemActionsConnecting => '正在连接';

  @override
  String get systemActionsUnavailable => '已开启，暂时连不上，正在重试';

  @override
  String get systemActionsUnsupported => '这个版本用不了';

  @override
  String get systemActionsToggleFailed => '未能保存系统操作设置。请重试。';

  @override
  String get systemActionsRemoteTitle => '当前连的是远程主机';

  @override
  String get systemActionsRemoteHint => '系统操作只在本机引擎的对话里有效';

  @override
  String get systemActionsOnScreenTitle => '只在 DSH Go 在屏幕上时有效';

  @override
  String get systemActionsOnScreenBody => '系统限制后台执行这些操作。AI 打开别的应用后，需等你切回 DSH Go 才能继续。';

  @override
  String get systemActionsCanTitle => '能做的';

  @override
  String get systemActionsCanOpen => '打开应用或链接';

  @override
  String get systemActionsCanOpenHint => '应用要写包名，不能按名字找';

  @override
  String get systemActionsCanPages => '日历、拨号、分享、导航';

  @override
  String get systemActionsCanPagesHint => '打开系统界面，最后一步由你确认';

  @override
  String get systemActionsCanSettings => '部分系统设置页';

  @override
  String get systemActionsCanSettingsHint => '移动网络、显示、声音、NFC 和本应用的通知';

  @override
  String get systemActionsCanNotify => '发通知';

  @override
  String get systemActionsCanNotifyHint => '发出去不代表你已经看到';

  @override
  String get systemActionsCanClipboard => '写剪贴板';

  @override
  String get systemActionsCanClipboardHint => '可以把内容写入剪贴板，但不会读取已有内容。';

  @override
  String get systemActionsCanHandoff => '交还给你';

  @override
  String get systemActionsCanHandoffHint => '遇到登录或验证码时，由你处理。完成后回到 DSH Go 点「继续」。';

  @override
  String get systemActionsCannotTitle => '做不到的';

  @override
  String get systemActionsCannotScreen => '看屏幕、点按其他应用';

  @override
  String get systemActionsCannotScreenHint => '系统不允许';

  @override
  String get systemActionsCannotOther => '读剪贴板、按名字找应用、短信';

  @override
  String get systemActionsCannotOtherHint => '无可靠系统接口，AI 会直接提示不支持';

  @override
  String get systemActionsConfirmTitle => '确认方式';

  @override
  String get systemActionsConfirmValue => '跟随权限';

  @override
  String get systemActionsConfirmHint => '跟随对话权限：默认每次询问，「完全权限」下不问';

  @override
  String get systemActionsPermissionNote => '系统操作共用此处权限：「完全权限」时不询问，其余情况每次先问你。';

  @override
  String get systemActionsLogHint => '记录操作类型和结果，不记录操作内容。';

  @override
  String get systemActionsLogEmptyHint => '目前没有记录。AI 执行系统操作后，结果会显示在这里。';

  @override
  String get systemActionsOpenedUi => '已打开界面';

  @override
  String get systemActionsResultUnknown => '结果未知';

  @override
  String get systemActionsNotSupported => '不支持';

  @override
  String get systemActionsNotRun => '没有执行';

  @override
  String get systemActionsDisclosureTitle => '开启系统操作前';

  @override
  String get systemActionsDisclosureIntro => '开启后，AI 可在对话里替你打开应用和系统页面，先了解这几点：';

  @override
  String get systemActionsDisclosureWhatTitle => '能做什么';

  @override
  String get systemActionsDisclosureWhatBody => '打开应用/链接及日历、拨号、分享、导航页，发通知、写剪贴板，或把步骤交还给你。\n\n若当前版本支持系统提醒，还可设闹钟和计时器。';

  @override
  String get systemActionsDisclosureWhenTitle => '什么时候做';

  @override
  String get systemActionsDisclosureWhenBody => '仅在对话需要且 DSH Go 位于前台时执行。默认每次询问，「完全权限」对话除外。';

  @override
  String get systemActionsDisclosureWhoTitle => '发给谁';

  @override
  String get systemActionsDisclosureWhoBody => '执行结果会回到对话，并发送给当前所选模型。';

  @override
  String get systemActionsDisclosureNeverTitle => '不会做什么';

  @override
  String get systemActionsDisclosureNeverBody => '不看屏幕、不点按其他应用、不读剪贴板；拨号、分享、建日程的最后一步由你确认。';

  @override
  String get systemActionsDisclosureStopTitle => '怎么停';

  @override
  String get systemActionsDisclosureStopBody => '随时可在此关闭；交还提示里也可点「停止」。';

  @override
  String get systemActionsHandoffTitle => '轮到你来操作';

  @override
  String get systemActionsHandoffNote => '处理完切回 DSH Go 点「继续」。「继续」仅代表你已确认，AI 看不到其他应用里的操作。';

  @override
  String get systemActionsHandoffFailed => '未能记录你的确认。如果提示还在，请再点一次。';

  @override
  String get systemActionsResultOpened => '已打开界面，但无法确认后续是否办完。';

  @override
  String get systemActionsResultContinued => '你点了「继续」——仅表示你已确认，不代表其他应用里的步骤已完成。';

  @override
  String get systemActionsResultNotified => '通知已发出，不确定你有没有看到。';

  @override
  String get systemActionsResultReminder => '已交给系统提醒，到点由系统触发，不会唤醒引擎。';

  @override
  String get systemActionsResultClipboard => '文字已写入剪贴板。';

  @override
  String get systemActionsResultUnknownDetail => '调用可能已发出但结果未知。不会自动重试，请自行确认实际状态。';

  @override
  String get systemActionsResultUnsupported => '鸿蒙版不支持这个动作，没有执行。';

  @override
  String get systemActionsResultOffScreen => 'DSH Go 不在屏幕上，没有执行。';

  @override
  String get systemActionsResultUnavailable => '系统操作未开或暂连不上，未执行。请到「设置 → 系统操作」查看。';

  @override
  String get systemActionsResultStopped => '已停止。';

  @override
  String get systemActionsResultTimeout => '等待超时，没有结果。';

  @override
  String get systemActionsResultNotRun => '没有执行。';

  @override
  String get catalogSystemActions => '系统操作';

  @override
  String get catalogSystemActionsSummary => '打开应用和系统页面';

  @override
  String get searchKwSystemActions => '手机操控,操作手机,代操作,打开应用,打开链接,日历,拨号,分享,导航,发通知,写剪贴板,交还,闹钟,计时器';

  @override
  String get themePackTitle => '主题包';

  @override
  String get themePackCreate => '创建主题包';

  @override
  String get themePackCreateHint => '调整配色、材质、字体和背景，实时预览效果';

  @override
  String get themePackImport => '导入主题包';

  @override
  String get themePackImportHint => '选择含有 theme.json 的 ZIP 压缩包';

  @override
  String get themePackCustomize => '自定义主题';

  @override
  String get themePackExport => '导出主题包（ZIP）';

  @override
  String get themePackRemove => '移除主题包';

  @override
  String get themePackMoreActions => '更多操作';

  @override
  String get themePackImported => '已导入并应用主题包。';

  @override
  String get themePackUpdated => '已更新并应用主题包。';

  @override
  String get themePackImportFailed => '无法导入主题包，请检查压缩包是否完整。';

  @override
  String themePackExported(String fileName, String destination) {
    return '已导出 $fileName（$destination）';
  }

  @override
  String get themePackExportFailed => '无法导出主题包，请检查可用空间后重试。';

  @override
  String themePackRemoved(String name) {
    return '已移除「$name」。';
  }

  @override
  String themePackApplied(String name) {
    return '已保存并应用「$name」。';
  }

  @override
  String get themePackNotAZip => '无法打开这个文件，请选择有效的 ZIP 压缩包。';

  @override
  String get themePackNoManifest => '压缩包中缺少 theme.json，请检查主题包是否完整。';

  @override
  String themePackInvalidManifest(String detail) {
    return '请检查 theme.json 的格式（$detail）。';
  }

  @override
  String themePackMissingAsset(String name) {
    return '主题包中缺少素材：$name。';
  }

  @override
  String get themePackMissingAssets => '主题包中缺少素材，请检查压缩包是否完整。';

  @override
  String themePackInvalidAsset(String name) {
    return '无法使用以下图片或字体：$name。';
  }

  @override
  String get themePackInvalidAssets => '主题包中有无法使用的图片或字体。';

  @override
  String get themePackTooLarge => '主题包或素材过大，请缩小文件后重试。';

  @override
  String get themePackStorageError => '无法保存主题包，请检查设备的可用空间。';

  @override
  String themePackCustomName(String name) {
    return '$name（自定义）';
  }

  @override
  String get themePackListSeparator => '、';

  @override
  String get themePackMoreOptions => '更多选项';

  @override
  String themePackCurrentValue(String source, String value) {
    return '$source，当前值为 $value';
  }

  @override
  String get themePackReset => '恢复默认';

  @override
  String get themePackInvalidColor => '请输入 6 位或 8 位十六进制色值';

  @override
  String get themePackPickColor => '选择颜色';

  @override
  String get themePackChinese => '中文';

  @override
  String get themePackEnglish => '英文';

  @override
  String themePackAssetLabel(String title, String fileName) {
    return '$title：$fileName';
  }

  @override
  String themePackFileMissing(String fileName) {
    return '找不到文件 $fileName，请重新选择后再保存。';
  }

  @override
  String get themePackAllColors => '全部颜色';

  @override
  String themePackChangedColors(int count) {
    return '全部颜色（已修改 $count 项）';
  }

  @override
  String get themePackReadImage => '无法读取图片，请重新选择。';

  @override
  String get themePackImageFormat => '请选择 PNG、WebP 或 GIF 图片。';

  @override
  String themePackInvalidImage(String code) {
    return '无法使用这张图片（$code），请选择其他图片。';
  }

  @override
  String get themePackReadFont => '无法读取字体文件，请重新选择。';

  @override
  String get themePackFontFormat => '请选择有效的 TTF 或 OTF 字体文件。';

  @override
  String get themePackNameRequired => '请填写主题名称。';

  @override
  String get themePackInvalidId => '主题 ID 不能与内置主题重复。请用小写字母或数字，可用短横线分隔，最多 40 个字符。';

  @override
  String themePackDuplicateId(String id) {
    return '主题 ID「$id」已被使用，请换一个。';
  }

  @override
  String get themePackGlyphRequired => '使用文字或印章样式时，请输入 1 至 4 个字符。';

  @override
  String get themePackHeroRequired => '请为新对话页选择一张主图。';

  @override
  String themePackFilesMissing(String files) {
    return '找不到以下素材：$files。请在对应设置中重新选择。';
  }

  @override
  String get updateCheck => '检查更新';

  @override
  String get updateAutoCheck => '自动检查更新';

  @override
  String get updateAutoCheckDaily => '每天检查一次';

  @override
  String get updateTileUnavailable => '暂时检查不了';

  @override
  String get updateUpToDate => '已是最新版本';

  @override
  String get updateCheckUnavailable => '暂时无法检查更新，请稍后重试。';

  @override
  String get updateDownloadInterrupted => '下载中断了';

  @override
  String get updateDownloadInterruptedMessage => '请检查网络后重试。重试会尝试从中断处继续下载。';

  @override
  String get updateDownloadUnavailable => '下载地址暂时打不开';

  @override
  String get updateDownloadUnavailableMessage => '稍后再试，或去发布页手动下载。';

  @override
  String get updateChecksumFailed => '安装包校验没通过';

  @override
  String get updateChecksumFailedMessage => '安装包和发布时的校验信息不一致，已删除。请重新下载。';

  @override
  String get updateChecksumMissing => '缺少校验信息';

  @override
  String get updateChecksumMissingMessage => '无法核对安装包，App 不会安装。可以去发布页核对说明。';

  @override
  String get updateStorageWriteFailed => '无法保存安装包';

  @override
  String get updateStorageWriteFailedMessage => '请检查存储空间，腾出空间后重试。';

  @override
  String get updateFreeSpaceRetry => '清理一些空间后重试。';

  @override
  String updateSpaceRequired(String size) {
    return '需要约 $size 可用空间，清理后重试。';
  }

  @override
  String get updateSettingsOpenFailed => '没能打开系统设置';

  @override
  String get updateSettingsOpenFailedMessage => '到「设置 → 应用 → DSH Go」里允许「安装未知应用」，再回来安装。';

  @override
  String get updateInstallCancelled => '已取消安装';

  @override
  String get updateInstallCancelledMessage => '安装包还在，随时可以再装。';

  @override
  String get updateInstallUnconfirmed => '尚未确认安装结果';

  @override
  String get updateInstallUnconfirmedMessage => '安装包已保留。请先查看系统提示，确认没有在安装，再决定是否重试。';

  @override
  String get updateSignatureMismatch => '签名不一致，不能直接覆盖';

  @override
  String get updateSignatureMismatchMessage =>
      '新旧安装包的签名不同，无法覆盖。优先找与当前版本签名相同的安装包。\n\n如果确实要卸载重装，请先备份；卸载会清空本机对话、Linux 环境和设置。';

  @override
  String get updateWrongPackage => '不是 DSH 的安装包';

  @override
  String get updateWrongPackageMessage => '下载的文件不是 DSH Go 安装包，已删除。请到发布页核对后重试。';

  @override
  String get updateDowngradeBlocked => '不能降级安装';

  @override
  String get updateDowngradeBlockedMessage => '手机上的 DSH 比这个安装包还新。';

  @override
  String get updateIncompatible => '和这台手机不兼容';

  @override
  String get updateIncompatibleMessage => '这个安装包的 Android 版本或处理器架构要求与本机不符。请去发布页选择适合本机的安装包。';

  @override
  String get updatePackageCorrupt => '安装包已损坏';

  @override
  String get updatePackageCorruptMessage => '已删除，请重新下载。';

  @override
  String get updateInstallBlocked => '安装被拦截了';

  @override
  String get updateInstallBlockedMessage => '请先查看系统提示。有确认弹窗时选「安装」；系统安装器无法继续时，可在「安装方式」里选择已配置的 Shizuku 或本机 ADB，仍需系统确认。';

  @override
  String get updateInstallIncomplete => '安装没有完成';

  @override
  String get updateInstallIncompleteMessage => '请查看系统是否还在安装。确认已结束后可以重试，或从发布页重新下载。';

  @override
  String updateBrowserOpenFailed(String host, String path) {
    return '没能打开浏览器，请手动访问 $host$path';
  }

  @override
  String updateUpToDateVersion(String version) {
    return '已是最新版本 $version';
  }

  @override
  String updateCurrentVersion(String version) {
    return '当前 $version';
  }

  @override
  String get updateNewVersionFound => '发现新版本';

  @override
  String get updateReleaseNotes => '更新内容';

  @override
  String get updateNoReleaseNotes => '这个版本没有写更新说明。';

  @override
  String get updateInstallKeepsData => '同签名覆盖安装时，App 会退出，对话和设置会保留。';

  @override
  String get updateNoCompatiblePackage => '没有适合本机的安装包';

  @override
  String get updateDownloading => '正在下载';

  @override
  String updateDownloadSource(String source) {
    return '经由 $source';
  }

  @override
  String get updateDownloadInBackgroundNote => '关掉窗口也会继续下载';

  @override
  String get updateVerifyingPackage => '正在校验安装包…';

  @override
  String get updateVerifyingPackageNote => '确认文件和发布时一致';

  @override
  String get updateInstalling => '正在安装…';

  @override
  String get updateConfirmInstallNote => '在系统弹窗里确认安装';

  @override
  String get updatePackageDownloaded => '安装包已下载';

  @override
  String get updateReadyToInstall => '校验通过，可以安装了。';

  @override
  String get updateAllowInstall => '允许 DSH Go 安装更新';

  @override
  String get updateAllowInstallMessage => '在系统设置里允许 DSH Go 安装未知应用。返回后会继续，仍需在系统弹窗里确认安装。';

  @override
  String get updateOpenReleasePage => '打开发布页';

  @override
  String get updateUpdateNow => '立即更新';

  @override
  String get updateSkipVersion => '跳过这个版本';

  @override
  String get updateInstallWithSystem => '用系统安装器安装';

  @override
  String get updateSystemInstallerFailed => '没能打开系统安装器，请查看系统设置中的安装权限。';

  @override
  String get updateExportApk => '导出安装包';

  @override
  String get updateExportApkTitle => '导出安装包？';

  @override
  String get updateExportApkMessage => '把已校验的安装包复制到「下载/DSH-Go」。\n\n如果用其他工具重签，新签名的安装包不能覆盖现有版本，后续更新也要用同一个签名。';

  @override
  String updateExportApkDone(String path) {
    return '已存到「下载/$path」';
  }

  @override
  String get updateExportApkFailed => '没能导出安装包，请检查存储空间后重试。';

  @override
  String get updateCancelDownload => '取消下载';

  @override
  String get updateDownloadInBackground => '后台下载';

  @override
  String get updateVerifying => '正在校验…';

  @override
  String get updateInstallingBusy => '安装中…';

  @override
  String get updateOpenPermissionSettings => '去开启';

  @override
  String updateNoAbiPackage(String abi) {
    return '这个版本还没有 $abi 安装包，可以去发布页看看。';
  }

  @override
  String get updateNoPackage => '这个版本还没有安装包，可以去发布页看看。';

  @override
  String updateDownloadingPercent(int percent) {
    return '正在下载 $percent%';
  }

  @override
  String viewArtifactSaved(String value) {
    return '已存到 $value';
  }

  @override
  String get viewDownloadFolder => '下载/';

  @override
  String get viewArtifactNoPreview => '这个文件不支持预览，可以下载后打开。';

  @override
  String get viewArtifactNotText => '不是文本文件';

  @override
  String get viewArtifactLarge => '文件较大';

  @override
  String get viewArtifactMissing => '文件已经不在了';

  @override
  String get viewArtifactNotFile => '这不是文件';

  @override
  String get viewArtifactOpenFailed => '没能打开';

  @override
  String get viewArtifactMore => '更多操作';

  @override
  String get viewWorkspace => '工作区';

  @override
  String get viewArtifactEmpty => '空文件';

  @override
  String viewArtifactLines(int count) {
    return '文件较大，只显示前 $count 行';
  }

  @override
  String viewArtifactRows(int count) {
    return '只显示前 $count 行';
  }

  @override
  String get viewArtifactColumns => '只显示前 200 列';

  @override
  String viewArtifactWorksheet(int value) {
    return '工作表 $value';
  }

  @override
  String get viewArtifactEmptySheet => '空工作表';

  @override
  String get viewArtifactEmptyTable => '空表格';

  @override
  String get viewArtifactConvertFailed => '没能转换';

  @override
  String get viewArtifactConverting => '正在转换为 PDF 预览…';

  @override
  String get viewArtifactImageFailed => '没能打开图片，可以下载后尝试打开。';

  @override
  String get viewArtifactPhoneOpen => '用手机上的应用打开';

  @override
  String get viewArtifactPdfFailed => '打不开这个 PDF，换其他应用试试';

  @override
  String viewArtifactPages(int count) {
    return '共 $count 页';
  }

  @override
  String viewArtifactPage(int value) {
    return '第 $value 页';
  }

  @override
  String get viewBalanceInvalidKey => 'Key 无效，查不到余额';

  @override
  String get viewBalancePrefix => '余额 ';

  @override
  String get viewBalanceLowSuffix => '，余额不足';

  @override
  String get viewBalanceUnavailableSuffix => '，已不能调用';

  @override
  String get viewBalanceTopUp => '充值';

  @override
  String get viewBalanceTitle => 'DeepSeek 余额';

  @override
  String get viewBalanceKeyRequired => '填写 API Key 后可查询余额';

  @override
  String get viewBalanceKeyInvalid => '没能验证 API Key，请在账号设置里检查密钥。';

  @override
  String viewBalancePaid(String value) {
    return '充值 $value';
  }

  @override
  String viewBalanceGranted(String value) {
    return '赠送 $value';
  }

  @override
  String get viewBalanceLow => '余额不足';

  @override
  String get viewBalanceUnavailable => '当前无法查询余额';

  @override
  String get viewBalanceChecking => '正在查询余额…';

  @override
  String get viewBalanceCheckFailed => '没能查到余额，请稍后重试。';

  @override
  String get viewBalanceNoAlert => '不提醒';

  @override
  String get viewBalanceBannerHidden => '本次打开不再提醒余额';

  @override
  String get viewBalanceTurnOff => '不再提醒';

  @override
  String viewBalanceBelow(String value) {
    return '低于 $value';
  }

  @override
  String get viewBalanceAlert => '低余额提醒';

  @override
  String get viewBalanceThreshold => '提醒线';

  @override
  String get viewBalanceGoTopUp => '去充值';

  @override
  String viewBalanceRemaining(String value) {
    return '余额仅剩 $value';
  }

  @override
  String get viewBalanceModelDisabled => '余额不足，模型已停用';

  @override
  String get viewBalanceRestore => '充值后恢复';

  @override
  String get viewUiIncomplete => '视图没有生成完';

  @override
  String get viewUiInvalid => '这个视图格式有误';

  @override
  String get viewUiResend => '让它重发';

  @override
  String viewChartUnit(String value) {
    return '单位：$value';
  }

  @override
  String viewChartSeries(int value) {
    return '第 $value 组';
  }

  @override
  String get viewChartTotal => '合计';

  @override
  String get viewChartBar => '柱状图';

  @override
  String get viewChartHorizontalBar => '横向柱状图';

  @override
  String get viewChartLine => '折线图';

  @override
  String get viewChartDonut => '环形图';

  @override
  String viewUiResendMessage(Object value) {
    return '上一个 dsh-ui 视图无法显示：$value。请修正后重发。';
  }

  @override
  String viewUiBytesLimit(int first, int second) {
    return '视图有 $first 字节，超过上限 $second 字节';
  }

  @override
  String get viewUiEmptyCode => '代码块是空的';

  @override
  String viewUiInvalidJson(String message) {
    return '不是合法的 JSON（$message）';
  }

  @override
  String get viewUiJsonRepaired => '含注释或尾逗号，已忽略';

  @override
  String get viewUiExpectedObject => '应该是一个组件对象';

  @override
  String viewUiDepthLimit(int first, int second) {
    return '第 $first 层，超过上限 $second 层';
  }

  @override
  String get viewUiMissingType => '缺少 type';

  @override
  String viewUiUnknownComponent(String value) {
    return '未知组件 $value';
  }

  @override
  String viewUiAvailableTypes(String first, String second) {
    return '$first；可用：$second';
  }

  @override
  String viewUiExpectedChildren(int limit) {
    return '应该是 1 到 $limit 个组件的数组';
  }

  @override
  String viewUiHiddenItems(int count) {
    return '已截断：还有 $count 项没有显示';
  }

  @override
  String viewUiNodeLimit(int first, int second) {
    return '超过 $first 个组件，后 $second 项已截断';
  }

  @override
  String viewUiChildLimit(int first, int second) {
    return '超过 $first 项，后 $second 项已截断';
  }

  @override
  String get viewUiExpectedString => '应该是字符串';

  @override
  String viewUiTextLimit(int first, int second) {
    return '$first 个字符，超过上限 $second';
  }

  @override
  String get viewUiTextTruncated => '已截断：文字过长';

  @override
  String get viewUiExpectedFinite => '应该是有限的数';

  @override
  String get viewUiYes => '是';

  @override
  String get viewUiNo => '否';

  @override
  String get viewUiExpectedStringNumber => '应该是字符串或数字';

  @override
  String viewUiUnknownTone(String value) {
    return '未知 tone $value，已忽略；可用：good, warn, bad';
  }

  @override
  String viewUiUnknownChart(String value) {
    return '未知图表 $value，按柱状图画；可用：bar, hbar, line, donut';
  }

  @override
  String get viewUiExpectedCategories => '应该是非空的标签数组';

  @override
  String viewUiCategoryLimit(int first, int second) {
    return '$first 个类别，超过上限 $second';
  }

  @override
  String viewUiFirstPoints(int limit) {
    return '只显示前 $limit 个点';
  }

  @override
  String viewUiExpectedSeries(String shape) {
    return '应该是非空的数组，每项是 $shape';
  }

  @override
  String get viewUiSkippedSeries => '应该是数字数组，这组已跳过';

  @override
  String viewUiValuesCategories(int first, int second) {
    return '$first 个值对 $second 个类别，多的截掉、缺的留空';
  }

  @override
  String viewUiNonFiniteValues(int count) {
    return '$count 个值不是有限的数，已留空';
  }

  @override
  String get viewUiNoSeries => '没有一组能画的数据';

  @override
  String viewUiDonutSeries(int count) {
    return '环形图只画一组数据，其余 $count 组已忽略';
  }

  @override
  String get viewUiFirstSeries => '只画第一组数据';

  @override
  String viewUiSeriesLimit(int first, int second) {
    return '$first 组数据，超过上限 $second';
  }

  @override
  String viewUiFirstSeriesCount(int limit) {
    return '只显示前 $limit 组数据';
  }

  @override
  String get viewUiNoFiniteValues => '没有一个有限的数值';

  @override
  String viewUiTruncated(String value) {
    return '已截断：$value';
  }

  @override
  String viewUiExpectedCompare(int limit, String shape) {
    return '应该是 2 到 $limit 项的数组，每项是 $shape';
  }

  @override
  String viewUiItemLimit(int first, int second) {
    return '$first 项，超过上限 $second';
  }

  @override
  String viewUiFirstItems(int limit) {
    return '只显示前 $limit 项';
  }

  @override
  String viewUiSkippedCompare(String shape) {
    return '应该是 $shape，已跳过';
  }

  @override
  String get viewUiSkippedItemLabel => '应该是非空字符串，这项已跳过';

  @override
  String viewUiRowLimit(int first, int second) {
    return '$first 行，超过上限 $second';
  }

  @override
  String get viewUiSkippedRow => '应该是 [名称, 值]，已跳过';

  @override
  String get viewUiNoItems => '没有一项能画';

  @override
  String viewUiFirstRows(int limit) {
    return '每项只显示前 $limit 行';
  }

  @override
  String viewUiExpectedSteps(String shape) {
    return '应该是非空数组，每项是 $shape';
  }

  @override
  String viewUiStepLimit(int first, int second) {
    return '$first 步，超过上限 $second';
  }

  @override
  String viewUiFirstSteps(int limit) {
    return '已截断：只显示前 $limit 步';
  }

  @override
  String viewUiSkippedStep(String shape) {
    return '应该是 $shape，已跳过';
  }

  @override
  String viewUiUnknownStatus(String value) {
    return '未知状态 $value，按 todo 画；可用：done, current, todo, failed';
  }

  @override
  String get viewUiNoSteps => '没有一步能画';

  @override
  String viewUiUnknownCalloutTone(String value) {
    return '未知 tone $value，按 info 画；可用：info, good, warn, bad';
  }

  @override
  String viewUiExpectedOptions(int limit, String shape) {
    return '应该是 1 到 $limit 个选项的数组，每项是 $shape';
  }

  @override
  String viewUiOptionLimit(int first, int second) {
    return '$first 个选项，超过上限 $second';
  }

  @override
  String viewUiFirstOptions(int limit) {
    return '已截断：只显示前 $limit 个选项';
  }

  @override
  String viewUiDuplicateLabel(String value) {
    return '重复的 label $value，已跳过';
  }

  @override
  String get viewUiNoOptions => '没有一个能用的选项';

  @override
  String viewUiSummaryBody(String value) {
    return '[视图] $value';
  }

  @override
  String viewUiSummaryTitleBody(String first, String second) {
    return '[视图] $first：$second';
  }

  @override
  String get viewUiSummaryInvalid => '[视图]（格式有误，未能显示）';

  @override
  String viewUiSummaryText(String value) {
    return '文字：$value';
  }

  @override
  String viewUiSummaryChart(String summary) {
    return '图表：$summary';
  }

  @override
  String viewUiSummaryCompare(String value) {
    return '对比：$value';
  }

  @override
  String viewUiSummarySteps(String value) {
    return '步骤：$value';
  }

  @override
  String viewUiSummaryCallout(String value) {
    return '提示：$value';
  }

  @override
  String viewUiSummaryOptions(String value) {
    return '选项：$value';
  }

  @override
  String viewUiSummaryConfirm(String first, String second) {
    return '确认：$first/$second';
  }

  @override
  String viewUiReplyChoice(String value) {
    return '选择：$value';
  }

  @override
  String viewUiReplyConfirm(String value) {
    return '确认：$value';
  }

  @override
  String viewUiReplyCancel(String value) {
    return '取消：$value';
  }

  @override
  String viewUiReplyOther(String value) {
    return '其他：$value';
  }

  @override
  String get viewUiFreeTextHint => '其他（自己填）';

  @override
  String viewUiChosenOther(String value) {
    return '已填写：$value';
  }

  @override
  String viewUiChosen(String value) {
    return '已选择：$value';
  }

  @override
  String get viewUiConfirmed => '已确认';

  @override
  String viewUiConfirmedValue(String value) {
    return '已确认：$value';
  }

  @override
  String viewUiCancelledValue(String value) {
    return '已取消：$value';
  }

  @override
  String get viewUiReplied => '已回复';

  @override
  String get viewUiGenerating => '正在生成视图';

  @override
  String get viewUiReplyAfterEnd => '回复结束后可选';

  @override
  String get viewUiExpired => '已失效';

  @override
  String get viewUiNotStarted => '未开始';

  @override
  String get viewUiMultiple => '可多选';

  @override
  String get viewSuggestWorkspace => '看看工作区';

  @override
  String get viewSuggestWorkspacePrompt => '看看工作区里现在有哪些文件和项目，简单介绍一下。';

  @override
  String get viewSuggestWordCount => '写个小脚本';

  @override
  String get viewSuggestWordCountPrompt => '写一个 Python 脚本：统计一个文本文件里出现最多的 20 个词，并运行一次给我看结果。';

  @override
  String get viewSuggestNode => '新建项目';

  @override
  String get viewSuggestNodePrompt => '在工作区新建一个 Node.js 项目，配好 TypeScript 和一个最小的单元测试。';

  @override
  String get viewSuggestGit => '讲讲 Git';

  @override
  String get viewSuggestGitPrompt => '用一个具体例子解释 git rebase 和 git merge 的区别，各自什么时候用。';

  @override
  String get viewSuggestWorkspaceHint => '列出文件和项目';

  @override
  String get viewSuggestWordCountHint => '统计词频并跑一次';

  @override
  String get viewSuggestNodeHint => 'Node.js 带测试';

  @override
  String get viewSuggestGitHint => 'rebase 和 merge';

  @override
  String get viewRecentChatHint => '继续这个对话';

  @override
  String get viewTipNext => '下一条小技巧';

  @override
  String viewTipLabel(String value) {
    return '小技巧：$value';
  }

  @override
  String get viewTipSteer => '生成中长按发送键，可以插话、排队或打断';

  @override
  String get viewTipMidRun => 'AI 干活时也能发消息，它下一步就会看到';

  @override
  String get viewTipSlash => '输入 / 唤出指令：压缩上下文、切换模型等';

  @override
  String get viewTipMention => '输入 @ 可直接引用工作区文件或别的对话';

  @override
  String get viewTipReplyMenu => '长按 AI 的回复，可以复制、引用或重新生成';

  @override
  String get viewTipEditResend => '长按自己的消息，可以改写后重发，原对话不动';

  @override
  String get viewTipQuote => '选中回复里的一段，点「引用」就只追问那一段';

  @override
  String get viewTipTitleDetails => '点顶部的对话标题，能看改动、文件和终端';

  @override
  String get viewTipContextRing => '发送键旁的小圆环是上下文用量，点开看详情';

  @override
  String get viewTipDrawerMenu => '长按侧栏里的对话，可以置顶、改名或归档';

  @override
  String get viewTipSearch => '支持全文搜索的主机，连聊天内容也能一起搜';

  @override
  String get viewTipSettingsSearch => '长按侧栏的设置键，可以直接搜索设置项';

  @override
  String get viewTipQuickPanel => '在对话页向左滑，打开快捷入口';

  @override
  String get viewTipFolderNewChat => '长按侧栏的文件夹，可以直接在里面开新对话';

  @override
  String get viewTipSwitchHost => '点侧栏底部的主机名，可以切到电脑上的 DSH';

  @override
  String get viewTipPasteImage => '输入法里的截图和贴图，可以直接贴进输入框';

  @override
  String get viewTipLauncher => '长按桌面图标，可以直接开新对话';

  @override
  String get viewTipActivityStrip => '生成时点一下状态条，看这一轮的完整轨迹';

  @override
  String get viewTipImageZoom => '看图时双击放大、双指缩放，长按可以保存';

  @override
  String get viewTipQueuedRecall => '排队中的消息可以撤回到输入框再改';

  @override
  String get viewTipKeyboard => '接了键盘：Ctrl+Enter 发送，连按两次 Esc 停止';

  @override
  String get viewTipShareIn => '从别的 App 分享文字或图片给 DSH Go，直接开新对话';

  @override
  String get viewTipShareSelect => '分享对话时长按再滑动，可以一次选中多条消息';

  @override
  String get viewTipChartDrag => '回复里的图表可以左右拖动，看每个点的数值';

  @override
  String get viewTipCopyPath => '改动卡里长按某个文件，可以复制它的路径';

  @override
  String get viewTipAnswerInline => 'AI 向你提问时，直接在输入框里打字就是回答';

  @override
  String get viewTipWallpaper => '壁纸可以拖动、缩放，还能调模糊和明暗';

  @override
  String get viewTipModelHere => '这里就能换模型、预设和权限，只对这次对话生效';

  @override
  String get viewNewChatFolder => '文件夹';

  @override
  String get viewNewChatPresetTitle => '这次对话的预设';

  @override
  String get viewNewChatPermissionTitle => '这次对话的权限';

  @override
  String get viewNewChatDefault => '默认';

  @override
  String get viewNewChatUnavailable => '不可用';

  @override
  String get viewNewChatChange => '更改';

  @override
  String get viewNewChatModesFailed => '没能设置预设或权限，消息还没发出';

  @override
  String get viewGreetingMorning => '早上好';

  @override
  String get viewGreetingNoon => '中午好';

  @override
  String get viewGreetingAfternoon => '下午好';

  @override
  String get viewGreetingEvening => '晚上好';

  @override
  String get viewGreetingNight => '夜深了';

  @override
  String get viewEmptySubtitle => '今天想做点什么？';

  @override
  String get viewEmptyStarting => '正在启动引擎…';

  @override
  String get viewEmptyConnecting => '正在连接引擎…';

  @override
  String get viewEmptyDisconnected => '引擎未连接';

  @override
  String get viewEmptyReconnect => '重新连接';

  @override
  String viewEmptyWorkspace(String value) {
    return '在「$value」中';
  }

  @override
  String get viewEmptySwitchWorkspace => '切换工作区';

  @override
  String get viewEmptyHostDefaultDirectory => '主机默认目录';

  @override
  String get viewScheduleTitle => '自动化任务';

  @override
  String get viewScheduleRefreshFailed => '没能刷新';

  @override
  String get viewScheduleNone => '没有进行中的任务';

  @override
  String viewScheduleNext(String value) {
    return '下次 $value';
  }

  @override
  String get viewScheduleUntitled => '未命名任务';

  @override
  String get viewScheduleSendFailed => '没能发送';

  @override
  String get viewScheduleEnded => '已结束';

  @override
  String get viewScheduleUpcoming => '接下来';

  @override
  String get viewScheduleSending => '发送中…';

  @override
  String get viewScheduleRunNow => '立即运行';

  @override
  String get viewScheduleManage => '管理';

  @override
  String viewScheduleToday(String value) {
    return '今天 $value';
  }

  @override
  String viewScheduleTomorrow(String value) {
    return '明天 $value';
  }

  @override
  String viewScheduleYesterday(String value) {
    return '昨天 $value';
  }

  @override
  String viewScheduleWeekday(String first, String second) {
    return '周$first $second';
  }

  @override
  String get viewScheduleDue => '即将运行';

  @override
  String viewScheduleDaysAhead(int count) {
    return '$count 天后';
  }

  @override
  String viewScheduleDaysOverdue(int count) {
    return '已逾期 $count 天';
  }

  @override
  String viewScheduleSingleLabel(String title) {
    return '自动化任务：$title';
  }

  @override
  String viewScheduleCountLabel(int count) {
    return '$count 个自动化任务';
  }

  @override
  String get viewModelSelect => '选择模型';

  @override
  String get viewModelThinkingOff => '不思考';

  @override
  String get viewModelThinkingMinimal => '极少';

  @override
  String get viewModelThinkingLow => '低';

  @override
  String get viewModelThinkingMedium => '中';

  @override
  String get viewModelThinkingHigh => '高';

  @override
  String get viewModelThinkingMax => '最高';

  @override
  String viewModelLabel(String value) {
    return '模型：$value';
  }

  @override
  String viewModelEffortLabel(String value) {
    return '思考深度$value';
  }

  @override
  String get viewModelLoadFailed => '没能加载模型列表，请检查连接后重试。';

  @override
  String get viewModelDisconnected => '未连接引擎';

  @override
  String get viewModelConnectHint => '连接后即可选择模型';

  @override
  String get viewModelEffort => '思考深度';

  @override
  String get viewModelKeyRequired => '需要 API Key';

  @override
  String get viewModelProvidersHint => '支持 DeepSeek 和其他模型渠道';

  @override
  String get viewModelEnterKey => '填写 API Key';

  @override
  String get viewModelAddProvider => '添加其他渠道';

  @override
  String get viewModelNone => '还没有可用模型，请在设置里检查模型配置。';

  @override
  String get viewModelKeyHint => 'Key 可能还没生效或已过期';

  @override
  String get viewModelManageProviders => '管理渠道';

  @override
  String get viewContinuePrompt => '接着附件里这段对话聊：';

  @override
  String viewContinueRange(int first, int second, int third) {
    return '第 $first–$second 轮，共 $third 轮';
  }

  @override
  String viewContinueHeader(String value) {
    return '> 分享的 DSH Go 对话，$value\n';
  }

  @override
  String get viewContinueUser => '\n## 用户\n\n';

  @override
  String viewImageCount(int count) {
    return '$count 张图片';
  }

  @override
  String viewContinueAttachments(String value) {
    return '\n（附件：$value）\n';
  }

  @override
  String get viewContinueAssistant => '\n## 助手\n\n';

  @override
  String get viewContinueInterrupted => '\n（回复被中断）\n';

  @override
  String get viewContinueFailed => '（失败）';

  @override
  String get viewContinueDeclined => '（被拒绝）';

  @override
  String get viewContinueCancelled => '（已取消）';

  @override
  String get viewLinkWeek => '7 天';

  @override
  String get viewLinkMonth => '30 天';

  @override
  String get viewLinkForever => '永久';

  @override
  String get viewShareChat => '对话';

  @override
  String get viewShareNoPermission => '文件还没保存。请在系统设置里允许文件访问，再试一次。';

  @override
  String get viewShareOpenFailed => '没能打开分享菜单，请重试。';

  @override
  String get viewShareLinkFailed => '没能生成分享链接。可以稍后重试，或改为分享文件。';

  @override
  String viewShareLinkText(String first, String second) {
    return '「$first」，DSH Go 对话\n$second';
  }

  @override
  String get viewShareEmpty => '对话里还没有可分享的内容。';

  @override
  String viewShareMessageCount(int count) {
    return '$count 条消息';
  }

  @override
  String viewShareToolCount(int count) {
    return '$count 次工具调用';
  }

  @override
  String get viewShareFileHint => '用 DSH Go 打开，可回放或从这里继续对话。';

  @override
  String get viewShareWebHint => '生成离线网页文件，接收人用浏览器打开，无需联网。';

  @override
  String get viewShareMarkdownHint => '导出 Markdown 文本，可在编辑器里打开。';

  @override
  String get viewShareLinkHint => '内容会加密后上传。拿到完整链接的人可以查看。';

  @override
  String get viewSharePreview => '预览';

  @override
  String get viewShareWhole => '整段对话';

  @override
  String get viewShareScopeReply => '这条回复';

  @override
  String get viewShareScopePicked => '选中消息';

  @override
  String get viewShareThinking => '思考过程';

  @override
  String get viewShareIncludeTools => '工具调用';

  @override
  String get viewShareChatFile => '对话文件';

  @override
  String get viewShareWebPage => '网页';

  @override
  String get viewShareLink => '链接';

  @override
  String get viewShareAsImage => '图片';

  @override
  String get viewShareAsFile => '文件';

  @override
  String get viewShareAsText => '文字';

  @override
  String get viewShareRedacted => '密钥已隐藏';

  @override
  String get viewShareAdjust => '调整';

  @override
  String viewShareTooLarge(int value) {
    return '内容超过 $value MB，请少选一些消息后再试。';
  }

  @override
  String get viewShareCreateLink => '生成链接';

  @override
  String get viewShareStop => '停止分享';

  @override
  String get viewShareStopTitle => '让这个链接失效？';

  @override
  String get viewShareStopped => '链接已失效';

  @override
  String viewShareTurn(int value) {
    return '第 $value 轮';
  }

  @override
  String get viewReplayContinue => '从这里继续对话';

  @override
  String viewReplayTurns(int first, int second) {
    return '第 $first–$second 轮';
  }

  @override
  String viewReplaySeconds(int count) {
    return '$count 秒';
  }

  @override
  String viewReplayMinutes(int count) {
    return '$count 分钟';
  }

  @override
  String get viewReplayFull => '查看全文';

  @override
  String get viewReplayPause => '暂停';

  @override
  String get viewReplayRestart => '重新播放';

  @override
  String get viewReplayPlay => '播放';

  @override
  String viewReplaySpeed(int value) {
    return '倍速 $value×';
  }

  @override
  String get viewTemplatePaper => '纸张';

  @override
  String get viewTemplateGlass => '玻璃';

  @override
  String get viewTemplateCard => '卡片';

  @override
  String get viewShareBrandLine => '手机上的 DSH';

  @override
  String viewShareSteps(int count) {
    return '$count 步';
  }

  @override
  String get viewShareWebSearch => '联网搜索';

  @override
  String get viewShareOpenPage => '打开网页';

  @override
  String get viewShareRunCommand => '运行命令';

  @override
  String get viewShareReadFile => '查看文件';

  @override
  String get viewShareEditFile => '修改文件';

  @override
  String get viewShareSubagent => '子代理';

  @override
  String get viewShareSkill => '使用技能';

  @override
  String get viewSharePresentFiles => '交付文件';

  @override
  String get viewShareWorkflow => '工作流';

  @override
  String get viewSharePlugin => '调用插件';

  @override
  String get viewShareStars => '星标';

  @override
  String viewSharePluginTitle(String value) {
    return 'DSH 插件「$value」';
  }

  @override
  String viewShareInstallCommand(String value) {
    return '安装：dsh plugin add $value';
  }

  @override
  String viewSharePhoneInstall(String value) {
    return '手机上一键安装：$value';
  }

  @override
  String get viewShareImages => '图片';

  @override
  String get viewSharePickMessages => '选择消息';

  @override
  String viewShareDoneCount(int count) {
    return '完成（$count）';
  }

  @override
  String get viewShareImageMarker => '〔图片〕';

  @override
  String viewShareImagesMarker(int count) {
    return '〔$count 张图片〕';
  }

  @override
  String get viewShareYou => '你';

  @override
  String get viewShareImageFailed => '没能生成分享图片，请缩小分享范围后重试。';

  @override
  String get viewShareQuestion => '提问';

  @override
  String get viewShareModelSteps => '模型与过程';

  @override
  String get viewShareImagePreview => '分享图片预览';

  @override
  String get viewShareSaveImage => '保存图片';

  @override
  String viewScheduleHoursAhead(int count) {
    return '$count 小时后';
  }

  @override
  String viewScheduleHoursOverdue(int count) {
    return '已逾期 $count 小时';
  }

  @override
  String viewScheduleMinutesAhead(int count) {
    return '$count 分钟后';
  }

  @override
  String viewScheduleMinutesOverdue(int count) {
    return '已逾期 $count 分钟';
  }

  @override
  String viewScheduleSecondsAhead(int count) {
    return '$count 秒后';
  }

  @override
  String viewScheduleSecondsOverdue(int count) {
    return '已逾期 $count 秒';
  }

  @override
  String viewScheduleDate(String date, String clock) {
    return '$date $clock';
  }

  @override
  String viewScheduleYearDate(String year, String date, String clock) {
    return '$year年$date $clock';
  }

  @override
  String viewScheduleWeekdayName(String day) {
    String _temp0 = intl.Intl.selectLogic(day, {
      '1': '一',
      '2': '二',
      '3': '三',
      '4': '四',
      '5': '五',
      '6': '六',
      'other': '日',
    });
    return '$_temp0';
  }

  @override
  String viewReplayDate(String month, int day) {
    return '$month 月 $day 日';
  }

  @override
  String viewReplayHours(int count) {
    return '$count 小时';
  }

  @override
  String viewReplayHoursMinutes(int hours, int minutes) {
    return '$hours 小时 $minutes 分钟';
  }

  @override
  String viewUiHundredMillion(String value) {
    return '$value亿';
  }

  @override
  String viewUiTenThousand(String value) {
    return '$value万';
  }

  @override
  String viewUiMillion(String value) {
    return '${value}M';
  }

  @override
  String get viewListSeparator => '，';

  @override
  String get viewAttachmentSeparator => '、';

  @override
  String viewUiInvalidJsonOffset(String message, int offset) {
    return '不是合法的 JSON（$message，第 $offset 个字符附近）';
  }

  @override
  String get viewUiUnavailableChart => '图表无法显示';

  @override
  String get viewUiUnavailableMetric => '指标无法显示';

  @override
  String get viewUiUnavailableCompare => '对比无法显示';

  @override
  String get viewUiUnavailableSteps => '步骤无法显示';

  @override
  String get viewUiUnavailableCallout => '提示无法显示';

  @override
  String get viewUiUnavailableOptions => '选项无法显示';

  @override
  String get viewUiUnavailableConfirm => '确认无法显示';

  @override
  String get viewUiUnavailableText => '文字无法显示';

  @override
  String get viewUiUnavailableGroup => '这一组无法显示';

  @override
  String get viewUiUnavailablePart => '这部分无法显示';

  @override
  String viewScheduleSingleNextLabel(String title, String when) {
    return '自动化任务：$title，下次$when';
  }

  @override
  String viewScheduleCountNextLabel(int count, String when) {
    return '$count 个自动化任务，下次$when';
  }

  @override
  String get viewUiSkippedStepLabel => '应该是字符串，这步已跳过';

  @override
  String viewLabeledValue(String label, String value) {
    return '$label：$value';
  }

  @override
  String viewDescribedValue(String label, String description) {
    return '$label，$description';
  }

  @override
  String get viewSemicolonSeparator => '；';

  @override
  String viewChartSemantics(String kind, String data) {
    return '$kind。$data';
  }

  @override
  String viewMetricSemantics(String label, String value) {
    return '$label $value';
  }

  @override
  String viewMetricCaptionSemantics(String label, String value, String caption) {
    return '$label $value，$caption';
  }

  @override
  String viewScheduleZone(String rule, String city, String offset) {
    return '$rule（$city，$offset）';
  }

  @override
  String viewContinueNotice(String text) {
    return '\n（$text）\n';
  }

  @override
  String viewShareAltMarker(String alt) {
    return '〔$alt〕';
  }

  @override
  String get viewModelThinkingXhigh => '超高';

  @override
  String viewUiDialectWebOnly(String kind) {
    return '$kind，在网页版查看';
  }

  @override
  String get viewUiDialectKindInteractive => '可交互内容';

  @override
  String get viewUiDialectKindChart => '图表';

  @override
  String get viewUiDialectKindDiagram => '示意图';

  @override
  String get viewUiDialectKindImage => '图片';

  @override
  String get viewUiDialectKindAudio => '音频';

  @override
  String get viewUiDialectKindVideo => '视频';

  @override
  String get viewUiDialectKindScene => '3D 场景';

  @override
  String get viewUiDialectKindFiles => '文件树';

  @override
  String get viewUiDialectKindMap => '地图';

  @override
  String get viewUiDialectKindOther => '这部分';

  @override
  String get viewUiDialectInvalid => '这块内容在网页版查看';

  @override
  String get viewUiDialectNote => '在网页版查看';

  @override
  String get viewShowSource => '看源码';

  @override
  String get viewShowRendered => '看效果';

  @override
  String get viewPageClosed => '网页已关闭';

  @override
  String get viewPreviewBackdrop => '换背景';

  @override
  String get viewAudioUnsupported => '当前设备无法直接播放这段音频';

  @override
  String viewZipSummary(int count, String size) {
    return '$count 个文件，解压后 $size';
  }

  @override
  String get viewZipFilter => '筛选文件';

  @override
  String get viewZipNoMatch => '没有匹配的文件';

  @override
  String get viewZipEmpty => '压缩包是空的';

  @override
  String get viewZipUnreadable => '读不出压缩包里的目录';

  @override
  String get viewZipEncrypted => '已加密';

  @override
  String get viewAudioBack => '后退 15 秒';

  @override
  String get viewAudioForward => '前进 15 秒';

  @override
  String get viewPlaybackSpeed => '播放速度';

  @override
  String get viewUiPlotRange => '范围要写成 [最小, 最大]';

  @override
  String get viewUiPlotEmpty => '没有能画的函数、点或标记';

  @override
  String get viewUiQuizAnswer => 'answer 要指向一个选项：从 0 数的序号，或选项原文';

  @override
  String viewUiSummaryPlot(String value) {
    return '函数图：$value';
  }

  @override
  String viewUiSummaryQuiz(String value) {
    return '测验：$value';
  }

  @override
  String viewUiReplyForm(String value) {
    return '提交：$value';
  }

  @override
  String get viewUiSubmitted => '已提交';

  @override
  String viewUiSubmittedValue(String value) {
    return '已提交：$value';
  }

  @override
  String get viewUiSubmitAfterEnd => '回复结束后可以提交';

  @override
  String get viewUiQuizCorrect => '答对了';

  @override
  String get viewUiQuizWrong => '再想想';

  @override
  String viewUiQuizAnswerIs(String value) {
    return '正确答案：$value';
  }

  @override
  String get viewUiQuizCheck => '核对答案';

  @override
  String get viewUiQuizRetry => '再试一次';

  @override
  String get viewUiQuizPickAll => '选出所有正确的';

  @override
  String get viewChartArea => '面积图';

  @override
  String get viewAppUntitled => '小应用';

  @override
  String get viewAppStreaming => '正在编写小应用';

  @override
  String get viewAppWriting => '正在编写';

  @override
  String viewAppLines(int count) {
    return '$count 行';
  }

  @override
  String get viewAppIncomplete => '小应用代码不完整';

  @override
  String viewAppTooLarge(int size, int limit) {
    return '小应用大小为 $size KB，超过 $limit KB 上限，无法运行。';
  }

  @override
  String get viewAppUnsupported => '此设备不支持运行小应用，可在下方查看源代码。';

  @override
  String get viewAppStarting => '正在启动小应用';

  @override
  String get viewAppTapToRun => '点按运行';

  @override
  String get viewAppInFullscreen => '正在全屏运行';

  @override
  String get viewAppFullscreen => '全屏';

  @override
  String get viewAppReload => '重新运行';

  @override
  String get viewAppSource => '源代码';

  @override
  String get viewAppClosed => '小应用已停止';

  @override
  String viewAppErrors(int count) {
    return '$count 个错误';
  }

  @override
  String get viewAppFix => '让 AI 修复';

  @override
  String viewAppFixMessage(String title, String errors) {
    return '小应用「$title」运行出错：\n$errors\n请修复后重新给出完整的 dsh-app。';
  }

  @override
  String viewAppOpenLink(String host) {
    return '在浏览器中打开 $host？';
  }

  @override
  String get viewAppOk => '确定';

  @override
  String get viewAppLeft => '已阻止小应用跳转到其他页面，并重新加载原页面。';

  @override
  String get viewChartScatter => '散点图';

  @override
  String get viewChartBubble => '气泡图';

  @override
  String get viewChartRadar => '雷达图';

  @override
  String get viewChartGauge => '仪表盘';

  @override
  String get viewChartHeatmap => '热力图';

  @override
  String get viewChartStackedBar => '堆叠柱状图';

  @override
  String get viewChartStackedHorizontalBar => '堆叠横向柱状图';

  @override
  String get viewChartStackedArea => '堆叠面积图';

  @override
  String get viewChartCombo => '柱线组合图';

  @override
  String viewChartUnitRight(String value) {
    return '右轴：$value';
  }

  @override
  String viewChartAxisTitle(String label, String unit) {
    return '$label（$unit）';
  }

  @override
  String get viewChartX => 'x';

  @override
  String get viewChartY => 'y';

  @override
  String get viewChartSize => '大小';

  @override
  String viewChartTarget(String value) {
    return '目标 $value';
  }

  @override
  String get viewChartNoData => '暂无数据';

  @override
  String viewChartPointsSemantics(int count, String xLow, String xHigh, String yLow, String yHigh) {
    return '$count 个点，x 从 $xLow 到 $xHigh，y 从 $yLow 到 $yHigh';
  }

  @override
  String viewChartTrendSemantics(String value) {
    return '趋势斜率 $value';
  }

  @override
  String viewChartGaugeSemantics(String value, String low, String high) {
    return '$value，范围 $low 到 $high';
  }

  @override
  String viewChartHeatSemantics(int rows, int columns, String high, String low) {
    return '$rows 行 × $columns 列，最高 $high，最低 $low';
  }

  @override
  String viewChartSummaryPoints(String kind, int count) {
    return '$kind，$count 个点';
  }

  @override
  String viewChartSummaryHeat(int rows, int columns, String where, String value) {
    return '热力图 $rows×$columns，最高 $where=$value';
  }

  @override
  String viewChartUnknownKind(String value) {
    return '未知图表类型 $value，已改用柱状图。支持：bar, hbar, line, area, donut, scatter, radar, gauge, heatmap, gantt, funnel, waterfall, boxplot, candlestick';
  }

  @override
  String viewChartRadarAxes(int count) {
    return '雷达图需要 3–12 个轴（categories），当前有 $count 个，已改用柱状图';
  }

  @override
  String get viewChartStackedKinds => '仅 bar、hbar 和 area 支持堆叠，已忽略 stacked';

  @override
  String get viewChartSkippedPoints => '数据应为点数组，每个点必须包含 x 和 y。已跳过此组。';

  @override
  String viewChartBadPoints(int count) {
    return '$count 个点的 x 或 y 缺失或不是有限数值，已跳过';
  }

  @override
  String viewChartPointLimit(int first, int second) {
    return '$first 个点，超过上限 $second';
  }

  @override
  String viewChartGaugeRange(String low, String high) {
    return 'max 必须大于 min，范围已调整为 $low 到 $high';
  }

  @override
  String viewChartBadBands(int count) {
    return 'bands 中有 $count 项缺少 to 或 tone，已忽略';
  }

  @override
  String get viewChartExpectedMatrix => '请提供二维数组，每行包含一组数值';

  @override
  String viewChartHeatLimit(int max, int maxRows, int maxColumns, int rows, int columns) {
    return '热力图最多支持 $maxRows 行、$maxColumns 列，共 $max 格。当前仅显示前 $rows 行、$columns 列。';
  }

  @override
  String viewChartFirstCells(int rows, int columns) {
    return '仅显示前 $rows 行 × $columns 列';
  }

  @override
  String get viewChartGantt => '甘特图';

  @override
  String get viewChartFunnel => '漏斗图';

  @override
  String get viewChartWaterfall => '瀑布图';

  @override
  String get viewChartBoxplot => '箱线图';

  @override
  String get viewChartCandlestick => 'K 线图';

  @override
  String get viewChartToday => '今天';

  @override
  String get viewChartMilestone => '里程碑';

  @override
  String get viewChartProgress => '进度';

  @override
  String viewChartDayCount(int count) {
    return '$count 天';
  }

  @override
  String viewChartHoursText(String value) {
    return '$value 小时';
  }

  @override
  String viewChartDateRange(String from, String to) {
    return '$from – $to';
  }

  @override
  String viewChartTaskSemantics(String name, String from, String to) {
    return '$name：$from 到 $to';
  }

  @override
  String viewChartProgressSemantics(String value) {
    return '进度 $value';
  }

  @override
  String viewChartMilestoneSemantics(String name, String at) {
    return '$name：$at，里程碑';
  }

  @override
  String viewChartSummaryGantt(int count, String from, String to) {
    return '甘特图，$count 项，$from 到 $to';
  }

  @override
  String get viewChartShareOfFirst => '占首层';

  @override
  String get viewChartConversion => '转化率';

  @override
  String viewChartStageSemantics(String label, String value, String rate) {
    return '$label $value，转化 $rate';
  }

  @override
  String get viewChartRunningTotal => '累计';

  @override
  String viewChartStepSemantics(String label, String change, String total) {
    return '$label $change，累计 $total';
  }

  @override
  String viewChartTotalSemantics(String label, String total) {
    return '$label：合计 $total';
  }

  @override
  String get viewChartMedian => '中位数';

  @override
  String viewChartOutliers(int count) {
    return '$count 个异常值';
  }

  @override
  String viewChartBoxSemantics(String label, String min, String q1, String median, String q3, String max) {
    return '$label：最小 $min，下四分位 $q1，中位数 $median，上四分位 $q3，最大 $max';
  }

  @override
  String viewChartMedianOf(String label, String value) {
    return '$label 中位数 $value';
  }

  @override
  String get viewChartOpen => '开盘';

  @override
  String get viewChartHigh => '最高';

  @override
  String get viewChartLow => '最低';

  @override
  String get viewChartClose => '收盘';

  @override
  String get viewChartVolume => '成交量';

  @override
  String get viewChartChange => '涨跌';

  @override
  String viewChartCandleSemantics(
    int count,
    String from,
    String to,
    String high,
    String low,
    String close,
    String change,
  ) {
    return '$count 根，$from 到 $to：最高 $high，最低 $low，最后收盘 $close，涨跌 $change';
  }

  @override
  String viewChartSummaryCandles(int count, String close, String change) {
    return 'K 线 $count 根，最后收盘 $close（$change）';
  }

  @override
  String get viewChartExpectedTasks => '任务数组中的每项都需要 name、start，以及 end 或 days';

  @override
  String viewChartBadTasks(int count) {
    return '$count 项任务的 start 日期无效，已跳过。日期格式示例：2026-12-01';
  }

  @override
  String viewChartTaskSwapped(int count) {
    return '$count 项任务的 end 早于 start，已交换起止日期';
  }

  @override
  String get viewChartBadDate => '请输入有效日期，例如 2026-12-01';

  @override
  String viewChartItemLimit(int count, int limit) {
    return '$count 项，超过上限 $limit';
  }

  @override
  String viewChartFirstItems(int limit) {
    return '仅显示前 $limit 项';
  }

  @override
  String get viewChartExpectedStages => '阶段数组中的每项都需要 label 和 value';

  @override
  String viewChartNegativeStages(int count) {
    return '$count 个阶段的值小于 0，已按 0 显示';
  }

  @override
  String get viewChartExpectedSteps => '步骤数组中的每项都需要 label 和 value，合计项请标记为 total: true';

  @override
  String get viewChartExpectedBoxes => '每组箱线图数据都需要 values，或同时提供 min、q1、median、q3 和 max';

  @override
  String viewChartBadBoxes(int count) {
    return '$count 组数据中没有有效数值，已跳过';
  }

  @override
  String viewChartBoxOrder(int count) {
    return '$count 组数据的五个统计值不符合升序，已重新排序';
  }

  @override
  String viewChartBoxValueLimit(int limit) {
    return '每组最多读取 $limit 个数值';
  }

  @override
  String get viewChartExpectedCandles => 'K 线数组中的每项都需要 t、o、h、l 和 c';

  @override
  String viewChartBadCandles(int count) {
    return '$count 根 K 线的开盘价、最高价、最低价或收盘价无效，已跳过';
  }

  @override
  String viewChartCandleRange(int count) {
    return '$count 根 K 线的价格范围未涵盖开盘价和收盘价，已扩大范围';
  }

  @override
  String viewChartLastCandles(int limit) {
    return '仅显示最近 $limit 根 K 线';
  }

  @override
  String get viewChartOutliersName => '异常值';

  @override
  String get viewChartCountName => '个数';

  @override
  String get viewChartQuartiles => '四分位';

  @override
  String get viewChartWhiskers => '须线范围';

  @override
  String viewChartLongTasks(int count, int years) {
    return '$count 项任务持续时间超过 $years 年，已按 $years 年显示';
  }

  @override
  String get viewFullOpen => '全屏查看';

  @override
  String get viewFullReset => '重置缩放';

  @override
  String get viewFullPlotHint => '双指缩放，单指拖动，双击重置。';

  @override
  String get viewFullChartHint => '双指缩放，左右滑动查看。';

  @override
  String get viewFullChart => '图表';

  @override
  String get viewFullPlot => '函数图';

  @override
  String get viewFullTable => '表格';

  @override
  String get viewCardShareImage => '分享图片';

  @override
  String get viewCardCopyText => '复制文字';

  @override
  String get viewCardCopyData => '复制数据';

  @override
  String viewTimerAlarmText(String length) {
    return '$length计时结束';
  }

  @override
  String viewTimerAlarmHours(int count) {
    return '$count 小时';
  }

  @override
  String viewTimerAlarmMinutes(int count) {
    return '$count 分钟';
  }

  @override
  String viewTimerAlarmSeconds(int count) {
    return '$count 秒';
  }

  @override
  String get viewTimerAlarmChannel => '计时器';

  @override
  String get viewTimerAlarmOff => '通知已关闭。应用在后台时，计时结束后不会发出提醒。';

  @override
  String get viewTimerAlarmSettings => '开启通知';

  @override
  String get viewUiTimerStart => '开始';

  @override
  String get viewUiTimerPause => '暂停';

  @override
  String get viewUiTimerResume => '继续';

  @override
  String get viewUiTimerReset => '重新开始';

  @override
  String get viewUiTimerPaused => '已暂停';

  @override
  String get viewUiTimerDone => '时间到';

  @override
  String viewUiTimerDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '天');
    return '$_temp0';
  }

  @override
  String get viewUiTimerLeftTitle => '倒计时';

  @override
  String get viewUiTimerSinceTitle => '已过去';

  @override
  String viewUiTimerLeft(int days, String rest) {
    return '还有 $days 天 $rest';
  }

  @override
  String viewUiTimerSince(int days, String rest) {
    return '已过 $days 天 $rest';
  }

  @override
  String get viewUiTimerUntil => '请输入有效的倒计时时间，例如 2026-12-31T00:00:00+08:00';

  @override
  String get viewUiTimerSeconds => '请设置 1 秒至 1 天之间的计时时长';

  @override
  String viewUiSummaryTimer(String value) {
    return '计时：$value';
  }

  @override
  String viewUiChecklistFirst(int limit) {
    return '只显示前 $limit 项';
  }

  @override
  String viewUiChecklistProgress(int done, int total) {
    return '$done/$total';
  }

  @override
  String get viewUiChecklistAllDone => '全部完成';

  @override
  String get viewUiChecklistClear => '清空勾选';

  @override
  String viewUiSummaryChecklist(String value) {
    return '清单：$value';
  }

  @override
  String viewUiSummaryApp(String value) {
    return '[小应用] $value';
  }

  @override
  String get visitCalendarTitle => '使用日历';

  @override
  String get visitStreakLabel => '连续使用';

  @override
  String visitDaysUnit(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '天');
    return '$_temp0';
  }

  @override
  String get visitThisMonth => '本月';

  @override
  String get visitInAll => '累计';

  @override
  String get visitMonthPrevious => '上个月';

  @override
  String get visitMonthNext => '下个月';

  @override
  String visitDayCame(String date) {
    return '$date，已使用';
  }

  @override
  String get visitMilestoneFirst => '今天是你使用 DSH Go 的第一天';

  @override
  String get visitMilestone3 => '已连续使用 3 天';

  @override
  String get visitMilestone7 => '已连续使用 1 周';

  @override
  String get visitMilestone14 => '已连续使用 2 周';

  @override
  String get visitMilestone30 => '已连续使用 30 天';

  @override
  String get visitMilestone100 => '已连续使用 100 天';

  @override
  String get visitMilestone365 => '已连续使用 365 天，谢谢你的陪伴';

  @override
  String visitTopLine(int count) {
    return '已使用 $count 天';
  }

  @override
  String get talkHeatPastYear => '过去一年的对话';

  @override
  String talkHeatTurnsUnit(int count) {
    String _temp0 = intl.Intl.pluralLogic(count, locale: localeName, other: '轮');
    return '$_temp0';
  }

  @override
  String get talkHeatLess => '少';

  @override
  String get talkHeatMore => '多';

  @override
  String talkHeatBest(int count) {
    return '单日最多对话 $count 轮';
  }

  @override
  String get talkHeatEmpty => '完成一轮对话后，日历会标记今天。';

  @override
  String get talkHeatFilling => '正在加载历史对话…';

  @override
  String get wallpaperTitle => '壁纸';

  @override
  String get wallpaperDefault => '默认';

  @override
  String get wallpaperCustom => '自定义';

  @override
  String get wallpaperFrame => '调整位置';

  @override
  String get wallpaperBlur => '模糊';

  @override
  String get wallpaperLighten => '提亮';

  @override
  String get wallpaperDim => '压暗';

  @override
  String get wallpaperGuard => '自动调整文字对比度';

  @override
  String get wallpaperGuardHint => '关闭后按滑块设置显示。将所有滑块调到 0 即可查看原图。';

  @override
  String get wallpaperGuardMotionHint => '播放动图时只调整文字颜色，不遮盖画面。';

  @override
  String get wallpaperPlay => '播放动图';

  @override
  String get wallpaperPlayHint => '开启减少动效后，仅显示第一帧。';

  @override
  String get wallpaperPlayVideo => '播放视频';

  @override
  String get wallpaperPlayVideoHint => '开启减少动效或轻量模式后，仅显示第一帧。';

  @override
  String get wallpaperVolume => '视频声音';

  @override
  String get wallpaperReplaceMedia => '更换图片或视频';

  @override
  String get wallpaperReplace => '更换图片';

  @override
  String get wallpaperPreview => '预览';

  @override
  String get wallpaperPreviewPaused => '预览，动态播放已暂停';

  @override
  String get wallpaperPreviewReducedMotion => '预览，已减少动效，仅显示第一帧';

  @override
  String get wallpaperPreviewLightweight => '预览，轻量模式下仅显示第一帧';

  @override
  String get wallpaperFooter => '壁纸用于首页、对话和侧栏。浅色模式可提亮，深色模式可压暗。支持 PNG、JPEG、WebP 和 GIF，最大 15 MB。';

  @override
  String get wallpaperFooterMedia =>
      '壁纸用于首页、对话和侧栏。浅色模式可提亮，深色模式可压暗。图片支持 PNG、JPEG、WebP 和 GIF，最大 15 MB。MP4 视频最大 30 MB，默认静音循环播放。';

  @override
  String get wallpaperChanged => '壁纸已更换';

  @override
  String get wallpaperTooLarge => '图片超过 15 MB';

  @override
  String get wallpaperOverLimit => '文件超过 30 MB';

  @override
  String get wallpaperUnsupported => '支持 PNG、JPEG、WebP 和 GIF';

  @override
  String get wallpaperUnsupportedMedia => '支持 PNG、JPEG、WebP、GIF 和 MP4';

  @override
  String get wallpaperUnreadable => '无法读取这张图片';

  @override
  String get wallpaperUnavailable => '无法打开相册';

  @override
  String get wallpaperBroken => '无法读取';

  @override
  String get wallpaperEditorHint => '拖动调整位置，双指缩放';

  @override
  String get wallpaperEditorReset => '复原';

  @override
  String get wallpaperSampleTitle => '周末去海边';

  @override
  String get wallpaperSampleStatus => '刚刚';

  @override
  String get wallpaperSampleQuestion => '这周六适合去海边吗？';

  @override
  String get wallpaperSampleAnswer => '适合。周六午后晴，风力 2 级，浪高不到半米，是这周最好的一天。';

  @override
  String get wallpaperSampleNote => '傍晚降温明显，带一件薄外套。';

  @override
  String get wallpaperSampleTool => '查了 3 个天气来源';

  @override
  String get searchKwWallpaper => '背景,背景图,聊天背景,自定义背景,换背景,模糊,壁纸图片,动图,动态壁纸,GIF,视频壁纸,MP4,壁纸声音';

  @override
  String get webTitle => 'DSH 网页版';

  @override
  String get webRelayUnavailable => '通过 DSH Remote 中转连接时无法打开网页版，请在远程电脑上打开。';

  @override
  String get webLocalAppOnly => '本机地址包含启动令牌，仅可在应用内打开。';

  @override
  String get webEngineStatus => '引擎状态';

  @override
  String get webEngineStarting => '正在启动引擎';

  @override
  String get webEngineStartFailed => '引擎启动失败';

  @override
  String get webEngineNotRunning => '引擎未运行';

  @override
  String get webEngineProblem => '引擎运行异常';

  @override
  String get webStartingSoon => '正在准备网页版…';

  @override
  String get webStartToOpen => '网页版需要本机引擎。请先启动引擎。';

  @override
  String get webRestart => '重新启动';

  @override
  String get webStartEngine => '启动引擎';

  @override
  String get webSwitchToWeb => '切换到网页界面';

  @override
  String get webNativeFeatures => '原生功能';

  @override
  String get webSwitchToNative => '切回原生界面';

  @override
  String get webAppSettings => '应用设置';

  @override
  String get webSwitchHost => '切换主机';

  @override
  String get webAttachmentTooLarge => '附件过大，无法传到网页版。';

  @override
  String get webTextCopied => '已复制文字，请粘贴到输入框。';

  @override
  String get webAttachmentFailed => '附件未能传到网页版，请重新添加。';

  @override
  String get webHostUnavailable => '当前主机无法打开网页版';

  @override
  String get webPageClosed => '网页已关闭';

  @override
  String get webChatsWorkspaces => '对话与工作区';

  @override
  String get webRefresh => '刷新';

  @override
  String get webOpenInBrowser => '在浏览器中打开';

  @override
  String get webBrowserUnavailable => '无法在浏览器中打开';

  @override
  String get webReopen => '重新打开';

  @override
  String get webPageNotOpened => '页面加载失败';

  @override
  String get webCheckConnection => '请检查网络或引擎状态后重试。';

  @override
  String get webTargetSessionMissing => '网页版未找到此对话，已显示首页。';

  @override
  String get webTargetNotLoaded => '网页版尚未加载完成';

  @override
  String get webTargetSettingsMissing => '未找到此设置。请确认已登录并启用相关插件。';

  @override
  String get webTargetPluginMissing => '未找到此插件，请检查当前配置。';

  @override
  String get webTargetSidebarFailed => '无法打开侧栏。请先在网页版打开此对话，再重试。';

  @override
  String get webTargetCordisMissing => '未找到 Cordis 面板，插件可能已移除。';

  @override
  String get webTargetNewChatFailed => '无法新建对话，已显示网页版首页。';

  @override
  String get webTargetPageFailed => '无法直接打开此页面，已显示网页版首页。';

  @override
  String webConnectHostFirst(String name) {
    return '请先连接「$name」，再打开网页版。';
  }

  @override
  String get webTargetTabMissing => '未找到此标签页，请检查相关插件是否已启用。';

  @override
  String get workspaceRecoveryTitle => '工作区索引救援';

  @override
  String get workspaceRecoveryEnable => '启用工作区索引救援';

  @override
  String get workspaceRecoveryDisable => '恢复使用原索引';

  @override
  String get workspaceRecoveryHint => '本机工作区列表出错时，可切到备用索引查看已有对话。不会修复或删除原索引。';

  @override
  String get workspaceRecoveryActive => '已切至救援索引（原索引和救援索引都会保留）。';

  @override
  String get workspaceRecoveryEnableBody =>
      '将重启本机引擎并切到独立救援索引。原索引、对话文件、插件和凭据都不会删。\n\n首次启用会按现存目录重建列表：旧工作区名称、顺序、归档不会继承，空工作区或失效目录可能不显示；本机分组与置顶偏好保留。\n\n注意：这只是绕过故障，并未修复原索引。';

  @override
  String get workspaceRecoveryDisableBody =>
      '将重启本机引擎并切回原工作区索引，原故障可能复现。\n\n救援索引和期间新建的对话都会保留，但两边排序与归属不同步；原索引可能看不到新增会话，随时可再切回。';

  @override
  String get workspaceRecoveryEnableStart => '启用并重启';

  @override
  String get workspaceRecoveryDisableStart => '使用原索引并重启';

  @override
  String get workspaceRecoveryUnavailable => '当前版本不支持索引救援，请检查引擎状态或更新 App。';

  @override
  String get workspaceRecoveryRestartIncomplete => '模式已切，但还没确认旧引擎停稳，暂未重启。请等它停完再手动启动。';

  @override
  String get workspaceRecoverySaveFailed => '未能保存索引设置，引擎没有重启。请查看引擎状态和日志。';

  @override
  String get workspaceRecoveryFailed => '未能完成索引切换。当前选择以本页显示为准；可查看引擎状态和日志。';
}
