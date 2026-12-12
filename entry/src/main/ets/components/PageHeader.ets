import { AppColors, AppConfig, AppSizes, AppStrings } from '../common/Constants';

/**
 * 详情、发布、编辑、我的发布页面共用的顶部导航栏。
 * 返回按钮做成轻量胶囊，页面标题保持左对齐，和卡片式内容形成统一层次。
 *
 * 【讲解点】组件复用：
 * @Prop title 由父页面传入标题；onBack 是父页面传入的回调，
 * 点击按钮时执行 this.onBack()，具体用 router.back 还是 pageStack.pop 由父页面决定。
 */
@Component
export struct PageHeader {
  @Prop title: string = '';
  onBack: () => void = () => {
  };

  build() {
    Row({ space: AppSizes.smallGap }) {
      Button(AppStrings.back)
        .height(AppSizes.headerButtonHeight)
        .fontSize(AppSizes.fontCaption)
        .fontWeight(FontWeight.Medium)
        .fontColor(AppColors.primary)
        .backgroundColor(AppColors.primaryLight)
        .borderRadius(AppSizes.pillRadius)
        .padding({ left: AppSizes.smallGap, right: AppSizes.chipPadding })
        .onClick(() => {
          this.onBack();
        })

      Text(this.title)
        .fontSize(AppSizes.fontTitle)
        .fontWeight(FontWeight.Bold)
        .fontColor(AppColors.textPrimary)
        .maxLines(AppConfig.singleLineMaxLines)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .layoutWeight(1)
    }
    .width(AppSizes.fullWidth)
    .height(AppSizes.navBarHeight)
    .padding({ left: AppSizes.pagePadding, right: AppSizes.pagePadding })
    .backgroundColor(AppColors.surface)
    .alignItems(VerticalAlign.Center)
    .shadow({
      radius: AppSizes.cardShadowRadius,
      color: AppColors.shadowSoft,
      offsetX: 0,
      offsetY: AppSizes.cardShadowOffsetY
    })
  }
}
