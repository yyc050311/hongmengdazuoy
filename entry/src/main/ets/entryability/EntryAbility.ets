/**
 * 应用入口 Ability。
 * 负责创建窗口、加载首页，并在应用启动时提前初始化 RelationalStore。
 *
 * 【讲解点】
 * - onCreate：应用创建时执行，提前 init 数据库；
 * - onWindowStageCreate：窗口阶段创建后 loadContent 加载 pages/Index；
 * - onDestroy / onBackground 等：生命周期日志，便于观察应用状态。
 */
import { AbilityConstant, ConfigurationConstant, UIAbility, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';
import { RdbUtils } from '../database/RdbUtils';

const DOMAIN: number = 0x0000;
const TAG: string = 'CampusMarket';

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    // 固定浅色模式，保证作业截图中的颜色一致
    this.context.getApplicationContext().setColorMode(ConfigurationConstant.ColorMode.COLOR_MODE_LIGHT);
    hilog.info(DOMAIN, TAG, 'EntryAbility onCreate');

    // 页面内部也会 await init，这里是提前预热；init 可重复调用
    RdbUtils.getInstance().init(this.context).catch((error: Error) => {
      hilog.error(DOMAIN, TAG, '数据库初始化失败: %{public}s', error.message);
    });
  }

  onDestroy(): void {
    hilog.info(DOMAIN, TAG, 'EntryAbility onDestroy');
  }

  /**
   * 【讲解点】窗口创建完成后加载首页：
   * pages/Index 对应 main_pages.json 中注册的页面；
   * 回调中判断 err.code，加载失败时输出日志。
   */
  onWindowStageCreate(windowStage: window.WindowStage): void {
    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        hilog.error(DOMAIN, TAG, '首页加载失败: %{public}s', JSON.stringify(err));
        return;
      }
      hilog.info(DOMAIN, TAG, '首页加载成功');
    });
  }

  onWindowStageDestroy(): void {
    hilog.info(DOMAIN, TAG, 'EntryAbility onWindowStageDestroy');
  }

  onForeground(): void {
    hilog.info(DOMAIN, TAG, 'EntryAbility onForeground');
  }

  onBackground(): void {
    hilog.info(DOMAIN, TAG, 'EntryAbility onBackground');
  }
}
