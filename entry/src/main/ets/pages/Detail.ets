import { common } from '@kit.AbilityKit';
import { promptAction } from '@kit.ArkUI';
import { AppColors, AppImages, AppSizes, AppStrings } from '../common/Constants';
import { formatDateTime, formatPrice, getProductImage } from '../common/ProductUtils';
import { PageHeader } from '../components/PageHeader';
import { RdbUtils } from '../database/RdbUtils';
import { createEmptyProduct, Product, ProductIdParams } from '../model/Product';

/**
 * 商品详情 NavDestination。
 * 首页通过 NavPathStack.pushPathByName 传入 ProductIdParams，
 * 本页在 NavDestination.onReady 中取参数并按 id 查库。
 *
 * 【录屏讲解点】
 * - handleNavReady / onReady：组件导航参数读取；
 * - loadProduct：按 productId 从 RelationalStore 查询；
 * - buildProductContent：大图、状态、价格、标签和描述；
 * - buildBottomBar：联系卖家 Toast 与页面返回。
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

  /**
   * 【讲解点】组件导航参数：
   * Navigation 的 onReady 会带 NavDestinationContext；
   * pathInfo.param 就是首页 pushPathByName 传入的 ProductIdParams。
   * hasLoaded 防止 onReady 重复触发导致重复查库。
   */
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

  /**
   * 【讲解点】按 ID 查询：
   * 先 await RdbUtils.init，再调用 getProductById；
   * 查不到时进入错误态，查到时把 Product 写入 @State 并刷新页面。
   */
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

  /** 联系卖家：在售商品发送联系请求，已售商品给出明确提示 */
  private handleContact(): void {
    if (this.product.isSold) {
      promptAction.showToast({ message: AppStrings.soldCannotContact });
      return;
    }
    promptAction.showToast({ message: AppStrings.contactRequestSent });
  }

  build() {
    NavDestination() {
      Column() {
        PageHeader({
          title: AppStrings.detailTitle,
          onBack: () => {
            // 【讲解点】详情页是 NavDestination，返回使用页面栈 pop，而不是 router.back。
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
    // 【讲解点】NavDestination 就绪后再读取参数，保证组件导航上下文可用。
    .onReady((context: NavDestinationContext) => {
      this.handleNavReady(context);
    })
  }

  /**
   * 【讲解点】详情内容布局：
   * Stack 叠加商品大图和“已售出”角标；外层 Column 承载信息卡；
   * 价格、标题、分类、成色、包邮、描述、卖家均来自 this.product。
   */
  @Builder
  buildProductContent() {
    Column({ space: AppSizes.itemGap }) {
      Stack({ alignContent: Alignment.TopEnd }) {
        Image(getProductImage(this.product.image))
          .width(AppSizes.fullWidth)
          .height(AppSizes.detailImageHeight)
          .objectFit(ImageFit.Cover)
          .alt(getProductImage(AppImages.defaultImage))

        if (this.product.isSold) {
          Text(AppStrings.sold)
            .fontSize(AppSizes.fontCaption)
            .fontWeight(FontWeight.Medium)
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
      .borderRadius(AppSizes.cardRadius)
      .border({
        width: AppSizes.borderWidth,
        color: AppColors.cardBorder
      })
      .shadow({
        radius: AppSizes.cardShadowRadius,
        color: AppColors.shadowSoft,
        offsetX: 0,
        offsetY: AppSizes.cardShadowOffsetY
      })
      .clip(true)

      Column({ space: AppSizes.itemGap }) {
        Row() {
          Text(formatPrice(this.product.price))
            .fontSize(AppSizes.fontPriceLarge)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.product.isSold ? AppColors.textTertiary : AppColors.price)

          Blank()

          Text(this.product.isSold ? AppStrings.sold : AppStrings.onSale)
            .fontSize(AppSizes.fontCaption)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.product.isSold ? AppColors.soldTagText : AppColors.success)
            .backgroundColor(this.product.isSold ?
              AppColors.soldTagBackground : AppColors.successLight)
            .padding({ left: AppSizes.smallGap, right: AppSizes.smallGap })
            .borderRadius(AppSizes.smallRadius)
        }
        .width(AppSizes.fullWidth)
        .alignItems(VerticalAlign.Center)

        Text(this.product.title)
          .width(AppSizes.fullWidth)
          .fontSize(AppSizes.fontHeadline)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppColors.textPrimary)
          .textAlign(TextAlign.Start)

        Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Start }) {
          Text(this.product.category)
            .fontSize(AppSizes.fontCaption)
            .fontWeight(FontWeight.Medium)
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
              .fontWeight(FontWeight.Medium)
              .fontColor(AppColors.success)
              .padding({ left: AppSizes.smallGap, right: AppSizes.smallGap })
              .margin({ right: AppSizes.smallGap, bottom: AppSizes.tinyGap })
              .backgroundColor(AppColors.successLight)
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

        Divider()
          .color(AppColors.divider)
          .strokeWidth(AppSizes.borderWidth)

        Row({ space: AppSizes.smallGap }) {
          Text(this.product.sellerName.length > 0 ?
            this.product.sellerName.substring(0, 1) : '')
            .width(AppSizes.avatarSize)
            .height(AppSizes.avatarSize)
            .textAlign(TextAlign.Center)
            .fontSize(AppSizes.fontSubtitle)
            .fontWeight(FontWeight.Medium)
            .fontColor(AppColors.primary)
            .backgroundColor(AppColors.primaryLight)
            .borderRadius(AppSizes.pillRadius)

          Column({ space: AppSizes.tinyGap }) {
            Text(AppStrings.sellerPrefix + this.product.sellerName)
              .fontSize(AppSizes.fontBody)
              .fontWeight(FontWeight.Medium)
              .fontColor(AppColors.textPrimary)

            if (this.product.createdAt > 0) {
              Text(AppStrings.publishedAtPrefix + formatDateTime(this.product.createdAt))
                .fontSize(AppSizes.fontCaption)
                .fontColor(AppColors.textTertiary)
            }
          }
          .alignItems(HorizontalAlign.Start)
        }
        .width(AppSizes.fullWidth)
        .alignItems(VerticalAlign.Center)
      }
      .width(AppSizes.fullWidth)
      .padding(AppSizes.pagePadding)
      .backgroundColor(AppColors.surface)
      .borderRadius(AppSizes.cardRadius)
      .border({
        width: AppSizes.borderWidth,
        color: AppColors.cardBorder
      })
      .shadow({
        radius: AppSizes.cardShadowRadius,
        color: AppColors.shadowSoft,
        offsetX: 0,
        offsetY: AppSizes.cardShadowOffsetY
      })
      .alignItems(HorizontalAlign.Start)

      Text(AppStrings.detailTip)
        .width(AppSizes.fullWidth)
        .fontSize(AppSizes.fontCaption)
        .fontColor(AppColors.textTertiary)
        .textAlign(TextAlign.Center)
        .padding({ top: AppSizes.tinyGap, bottom: AppSizes.smallGap })
    }
    .width(AppSizes.fullWidth)
    .padding({
      left: AppSizes.pagePadding,
      right: AppSizes.pagePadding,
      top: AppSizes.smallGap,
      bottom: AppSizes.pagePadding
    })
  }

  /**
   * 【讲解点】底部联系卖家：
   * Button 点击后调用 promptAction.showToast；
   * 外层使用悬浮卡片样式，和首页底部操作栏保持一致。
   */
  @Builder
  buildBottomBar() {
    Column() {
      Row() {
        Button(this.product.isSold ?
          AppStrings.soldContactDisabled : AppStrings.contactSeller)
          .width(AppSizes.fullWidth)
          .height(AppSizes.buttonHeight)
          .fontSize(AppSizes.fontSubtitle)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.product.isSold ?
            AppColors.soldTagText : AppColors.textOnPrimary)
          .backgroundColor(this.product.isSold ?
            AppColors.soldTagBackground : AppColors.primary)
          .borderRadius(AppSizes.pillRadius)
          .onClick(() => {
            this.handleContact();
          })
      }
      .width(AppSizes.fullWidth)
      .padding(AppSizes.floatingBarPadding)
      .backgroundColor(AppColors.surface)
      .borderRadius(AppSizes.floatingBarRadius)
      .border({
        width: AppSizes.borderWidth,
        color: AppColors.cardBorder
      })
      .shadow({
        radius: AppSizes.cardShadowRadius,
        color: AppColors.shadowStrong,
        offsetX: 0,
        offsetY: AppSizes.cardShadowOffsetY
      })
    }
    .width(AppSizes.fullWidth)
    .padding({
      left: AppSizes.pagePadding,
      right: AppSizes.pagePadding,
      top: AppSizes.smallGap,
      bottom: AppSizes.smallGap
    })
    .backgroundColor(AppColors.background)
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
