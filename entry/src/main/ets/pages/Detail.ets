import { common } from '@kit.AbilityKit';
import { promptAction } from '@kit.ArkUI';
import { AppColors, AppImages, AppSizes, AppStrings } from '../common/Constants';
import { formatPrice, getProductImage } from '../common/ProductUtils';
import { PageHeader } from '../components/PageHeader';
import { RdbUtils } from '../database/RdbUtils';
import { createEmptyProduct, Product, ProductIdParams } from '../model/Product';

/**
 * 商品详情 NavDestination。
 * 首页通过 NavPathStack.pushPathByName 传入 ProductIdParams，
 * 本页在 NavDestination.onReady 中取参数并按 id 查库。
 */
@Component
export struct ProductDetail {
  /** 由首页传入的导航页面栈，用于返回 */
  pageStack: NavPathStack = new NavPathStack();

  @State product: Product = createEmptyProduct();
  @State isLoading: boolean = true;
  @State isFound: boolean = false;
  @State errorMessage: string = '';

  private productId: number = 0;
  private hasLoaded: boolean = false;
  private rdbUtils: RdbUtils = RdbUtils.getInstance();

  /** NavDestination 就绪后读取路由参数 */
  private handleNavReady(context: NavDestinationContext): void {
    if (this.hasLoaded) {
      return;
    }
    this.hasLoaded = true;

    const params: ProductIdParams | undefined =
      context.pathInfo.param as ProductIdParams | undefined;
    if (params === undefined || params.productId <= 0) {
      this.isLoading = false;
      this.isFound = false;
      this.errorMessage = AppStrings.productNotFound;
      return;
    }

    this.productId = params.productId;
    this.loadProduct();
  }

  /** 按 productId 查询商品详情 */
  private async loadProduct(): Promise<void> {
    this.isLoading = true;
    this.errorMessage = '';
    try {
      if (this.productId <= 0) {
        this.isFound = false;
        this.errorMessage = AppStrings.productNotFound;
        return;
      }

      const context: common.Context = getContext(this) as common.Context;
      await this.rdbUtils.init(context);

      const result: Product | null = await this.rdbUtils.getProductById(this.productId);
      if (result === null) {
        this.isFound = false;
        this.errorMessage = AppStrings.productNotFound;
        return;
      }

      this.product = result;
      this.isFound = true;
    } catch (error) {
      this.isFound = false;
      this.errorMessage = AppStrings.loadFailed;
      console.error(`[CampusMarket] 查询商品详情失败: ${JSON.stringify(error)}`);
    } finally {
      this.isLoading = false;
    }
  }

  build() {
    NavDestination() {
      Column() {
        PageHeader({
          title: AppStrings.detailTitle,
          onBack: () => {
            this.pageStack.pop();
          }
        })

        if (this.isLoading) {
          this.buildLoadingState()
        } else if (!this.isFound) {
          this.buildErrorState()
        } else {
          Column() {
            Scroll() {
              this.buildProductContent()
            }
            .width(AppSizes.fullWidth)
            .layoutWeight(1)
            .scrollBar(BarState.Off)

            this.buildBottomBar()
          }
          .width(AppSizes.fullWidth)
          .layoutWeight(1)
        }
      }
      .width(AppSizes.fullWidth)
      .height(AppSizes.fullHeight)
      .backgroundColor(AppColors.background)
    }
    .hideTitleBar(true)
    .backgroundColor(AppColors.background)
    .onReady((context: NavDestinationContext) => {
      this.handleNavReady(context);
    })
  }

  /** 商品大图、标题、价格、描述等主要内容 */
  @Builder
  buildProductContent() {
    Column({ space: AppSizes.sectionGap }) {
      Stack({ alignContent: Alignment.TopEnd }) {
        Image(getProductImage(this.product.image))
          .width(AppSizes.fullWidth)
          .height(AppSizes.detailImageHeight)
          .objectFit(ImageFit.Cover)
          .alt(getProductImage(AppImages.defaultImage))

        if (this.product.isSold) {
          Text(AppStrings.sold)
            .fontSize(AppSizes.fontCaption)
            .fontColor(AppColors.textOnPrimary)
            .backgroundColor(AppColors.mask)
            .padding({
              left: AppSizes.smallGap,
              right: AppSizes.smallGap,
              top: AppSizes.tinyGap,
              bottom: AppSizes.tinyGap
            })
            .borderRadius(AppSizes.smallRadius)
            .margin({ top: AppSizes.smallGap, right: AppSizes.smallGap })
        }
      }
      .width(AppSizes.fullWidth)
      .height(AppSizes.detailImageHeight)

      Column({ space: AppSizes.itemGap }) {
        Text(formatPrice(this.product.price))
          .fontSize(AppSizes.fontPriceLarge)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.product.isSold ? AppColors.textTertiary : AppColors.price)

        Text(this.product.title)
          .width(AppSizes.fullWidth)
          .fontSize(AppSizes.fontHeadline)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppColors.textPrimary)
          .textAlign(TextAlign.Start)

        Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Start }) {
          Text(this.product.category)
            .fontSize(AppSizes.fontCaption)
            .fontColor(AppColors.primary)
            .padding({ left: AppSizes.smallGap, right: AppSizes.smallGap })
            .margin({ right: AppSizes.smallGap, bottom: AppSizes.tinyGap })
            .backgroundColor(AppColors.primaryLight)
            .borderRadius(AppSizes.smallRadius)

          if (this.product.condition.length > 0) {
            Text(this.product.condition)
              .fontSize(AppSizes.fontCaption)
              .fontColor(AppColors.textSecondary)
              .padding({ left: AppSizes.smallGap, right: AppSizes.smallGap })
              .margin({ right: AppSizes.smallGap, bottom: AppSizes.tinyGap })
              .backgroundColor(AppColors.inputBackground)
              .borderRadius(AppSizes.smallRadius)
          }

          if (this.product.isFreeShipping) {
            Text(AppStrings.freeShippingTag)
              .fontSize(AppSizes.fontCaption)
              .fontColor(AppColors.success)
              .padding({ left: AppSizes.smallGap, right: AppSizes.smallGap })
              .margin({ right: AppSizes.smallGap, bottom: AppSizes.tinyGap })
              .backgroundColor(AppColors.surface)
              .borderRadius(AppSizes.smallRadius)
          }
        }
        .width(AppSizes.fullWidth)

        Divider()
          .color(AppColors.divider)
          .strokeWidth(AppSizes.borderWidth)

        Text(AppStrings.descriptionLabel)
          .fontSize(AppSizes.fontSubtitle)
          .fontWeight(FontWeight.Medium)
          .fontColor(AppColors.textPrimary)

        Text(this.product.description.length > 0 ?
          this.product.description : AppStrings.noDescription)
          .width(AppSizes.fullWidth)
          .fontSize(AppSizes.fontBody)
          .fontColor(AppColors.textSecondary)
          .lineHeight(AppSizes.lineHeightBody)
          .textAlign(TextAlign.Start)

        Text(AppStrings.sellerPrefix + this.product.sellerName)
          .fontSize(AppSizes.fontBody)
          .fontColor(AppColors.textTertiary)
      }
      .width(AppSizes.fullWidth)
      .padding({
        left: AppSizes.pagePadding,
        right: AppSizes.pagePadding,
        bottom: AppSizes.pagePadding
      })
      .alignItems(HorizontalAlign.Start)
    }
    .width(AppSizes.fullWidth)
  }

  /** 固定在底部的联系卖家按钮 */
  @Builder
  buildBottomBar() {
    Row() {
      Button(AppStrings.contactSeller)
        .width(AppSizes.fullWidth)
        .height(AppSizes.buttonHeight)
        .fontSize(AppSizes.fontSubtitle)
        .fontWeight(FontWeight.Medium)
        .fontColor(AppColors.textOnPrimary)
        .backgroundColor(AppColors.primary)
        .borderRadius(AppSizes.pillRadius)
        .onClick(() => {
          promptAction.showToast({
            message: AppStrings.contactRequestSent
          });
        })
    }
    .width(AppSizes.fullWidth)
    .padding({
      left: AppSizes.pagePadding,
      right: AppSizes.pagePadding,
      top: AppSizes.smallGap,
      bottom: AppSizes.smallGap
    })
    .backgroundColor(AppColors.surface)
  }

  /** 加载中 */
  @Builder
  buildLoadingState() {
    Column({ space: AppSizes.smallGap }) {
      LoadingProgress()
        .width(AppSizes.loadingIndicatorSize)
        .height(AppSizes.loadingIndicatorSize)
        .color(AppColors.primary)

      Text(AppStrings.loadingProduct)
        .fontSize(AppSizes.fontBody)
        .fontColor(AppColors.textSecondary)
    }
    .width(AppSizes.fullWidth)
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center)
  }

  /** 数据不存在或加载失败 */
  @Builder
  buildErrorState() {
    Column({ space: AppSizes.smallGap }) {
      Text(this.errorMessage)
        .fontSize(AppSizes.fontBody)
        .fontColor(AppColors.textSecondary)
        .textAlign(TextAlign.Center)

      Button(AppStrings.retry)
        .width(AppSizes.retryButtonWidth)
        .height(AppSizes.buttonHeight)
        .fontSize(AppSizes.fontBody)
        .fontColor(AppColors.textOnPrimary)
        .backgroundColor(AppColors.primary)
        .borderRadius(AppSizes.pillRadius)
        .onClick(() => {
          this.loadProduct();
        })
    }
    .width(AppSizes.fullWidth)
    .layoutWeight(1)
    .padding(AppSizes.pagePadding)
    .justifyContent(FlexAlign.Center)
  }
}
