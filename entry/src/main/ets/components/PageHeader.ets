import { AppColors, AppConfig, AppSizes, AppStrings } from '../common/Constants';

/**
 * 详情、发布、编辑、我的发布页面共用的顶部导航栏。
 * 点击“返回”时由父页面决定具体行为，通常调用 router.back()。
 */
@Component
export struct PageHeader {
  @Prop title: string = '';
  onBack: () => void = () => {
  };

  build() {
    Row() {
      Button(AppStrings.back)
        .height(AppSizes.navBarHeight)
        .fontSize(AppSizes.fontBody)
        .fontColor(AppColors.primary)
        .backgroundColor(AppColors.transparent)
        .padding({ right: AppSizes.smallGap })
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
  }
}
