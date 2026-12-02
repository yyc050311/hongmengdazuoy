import { common } from '@kit.AbilityKit';
import { promptAction, router } from '@kit.ArkUI';
import { AppColors, AppConfig, AppRoutes, AppSizes, AppStrings } from '../common/Constants';
import { formatPrice, getProductImage } from '../common/ProductUtils';
import { PageHeader } from '../components/PageHeader';
import { RdbUtils } from '../database/RdbUtils';
import { Product, ProductIdParams } from '../model/Product';

/**
 * 我的发布页。
 * 查询当前卖家的商品，支持长按删除和跳转编辑页。
 */
@Entry
@Component
struct MyPublish {
  @State products: Product[] = [];
  @State isLoading: boolean = true;
  @State errorMessage: string = '';

  private rdbUtils: RdbUtils = RdbUtils.getInstance();

  /**
   * 每次页面显示时刷新。
   * 从编辑页返回后，onPageShow 会再次触发，从而看到最新数据。
   */
  onPageShow(): void {
    console.info('[CampusMarket] MyPublish onPageShow');
    this.refreshAfterWrite();
  }

  /**
   * RelationalStore 的写连接提交后，读连接极短时间内可能仍是旧快照。
   * 写操作完成后先显示加载态，稍等片刻再查询，保证列表立即反映最新数据。
   */
  private refreshAfterWrite(): void {
    this.isLoading = true;
    setTimeout(() => {
      this.loadProducts();
    }, AppConfig.rdbRefreshDelay);
  }

  /** 查询“我”发布的商品 */
  private async loadProducts(): Promise<void> {
    this.isLoading = true;
    this.errorMessage = '';
    try {
      const context: common.Context = getContext(this) as common.Context;
      await this.rdbUtils.init(context);
      this.products = await this.rdbUtils.getProductsBySeller(AppConfig.defaultSellerName);
      console.info(`[CampusMarket] MyPublish loadProducts count=${this.products.length}`);
    } catch (error) {
      this.errorMessage = AppStrings.loadFailed;
      console.error(`[CampusMarket] 加载我的发布失败: ${JSON.stringify(error)}`);
    } finally {
      this.isLoading = false;
    }
  }

  /** 跳转编辑页，用 productId 告诉编辑页要改哪一条 */
  private async openEdit(product: Product): Promise<void> {
    try {
      const params: ProductIdParams = {
        productId: product.id
      };
      await router.pushUrl({
        url: AppRoutes.edit,
        params: params
      });
    } catch (error) {
      console.error(`打开编辑页失败: ${JSON.stringify(error)}`);
    }
  }

  /** 长按商品时显示删除确认框 */
  private showDeleteDialog(product: Product): void {
    AlertDialog.show({
      title: AppStrings.confirmDeleteTitle,
      message: AppStrings.confirmDeleteMessage,
      autoCancel: true,
      alignment: DialogAlignment.Center,
      primaryButton: {
        value: AppStrings.cancel,
        action: () => {
        }
      },
      secondaryButton: {
        value: AppStrings.delete,
        fontColor: AppColors.danger,
        action: () => {
          this.deleteProduct(product.id);
        }
      }
    });
  }

  /** 从数据库删除并刷新列表 */
  private async deleteProduct(id: number): Promise<void> {
    try {
      const context: common.Context = getContext(this) as common.Context;
      await this.rdbUtils.init(context);
      await this.rdbUtils.deleteProduct(id);
      promptAction.showToast({ message: AppStrings.deleteSuccess });
      this.refreshAfterWrite();
    } catch (error) {
      console.error(`删除商品失败: ${JSON.stringify(error)}`);
      promptAction.showToast({ message: AppStrings.operationFailed });
    }
  }

  /** 切换在售/已售状态，直接更新单列字段 */
  private async toggleSoldStatus(product: Product): Promise<void> {
    try {
      const context: common.Context = getContext(this) as common.Context;
      await this.rdbUtils.init(context);
      await this.rdbUtils.updateSoldStatus(product.id, !product.isSold);
      promptAction.showToast({ message: AppStrings.statusUpdated });
      this.refreshAfterWrite();
    } catch (error) {
      console.error(`更新商品状态失败: ${JSON.stringify(error)}`);
      promptAction.showToast({ message: AppStrings.operationFailed });
    }
  }

  build() {
    Column() {
      PageHeader({
        title: AppStrings.myProductsTitle,
        onBack: () => {
          router.back();
        }
      })

      Text(AppStrings.longPressDeleteHint)
        .width(AppSizes.fullWidth)
        .fontSize(AppSizes.fontCaption)
        .fontColor(AppColors.textTertiary)
        .padding({
          left: AppSizes.pagePadding,
          right: AppSizes.pagePadding,
          top: AppSizes.smallGap,
          bottom: AppSizes.smallGap
        })

      if (this.isLoading) {
        this.buildLoadingState()
      } else if (this.errorMessage.length > 0) {
        this.buildErrorState()
      } else if (this.products.length === 0) {
        this.buildEmptyState()
      } else {
        this.buildProductList()
      }
    }
    .width(AppSizes.fullWidth)
    .height(AppSizes.fullHeight)
    .backgroundColor(AppColors.background)
  }

  /** 我的发布列表 */
  @Builder
  buildProductList() {
    List({ space: AppSizes.itemGap }) {
      ForEach(this.products, (product: Product) => {
        ListItem() {
          this.buildProductRow(product)
        }
        .gesture(
          LongPressGesture({ repeat: false })
            .onAction(() => {
              this.showDeleteDialog(product);
            })
        )
      }, (product: Product) => product.id.toString())
    }
    .width(AppSizes.fullWidth)
    .layoutWeight(1)
    .padding({
      left: AppSizes.pagePadding,
      right: AppSizes.pagePadding,
      bottom: AppSizes.pagePadding
    })
    .scrollBar(BarState.Off)
  }

  /** 单条商品：图片、信息、编辑按钮 */
  @Builder
  buildProductRow(product: Product) {
    Row({ space: AppSizes.itemGap }) {
      Image(getProductImage(product.image))
        .width(AppSizes.listImageSize)
        .height(AppSizes.listImageSize)
        .objectFit(ImageFit.Cover)
        .borderRadius(AppSizes.smallRadius)

      Column({ space: AppSizes.tinyGap }) {
        Row({ space: AppSizes.smallGap }) {
          Text(product.title)
            .fontSize(AppSizes.fontSubtitle)
            .fontWeight(FontWeight.Medium)
            .fontColor(AppColors.textPrimary)
            .maxLines(AppConfig.productTitleMaxLines)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .layoutWeight(1)

          Text(product.isSold ? AppStrings.sold : AppStrings.onSale)
            .fontSize(AppSizes.fontCaption)
            .fontColor(product.isSold ? AppColors.soldTagText : AppColors.success)
            .backgroundColor(product.isSold ?
              AppColors.soldTagBackground : AppColors.inputBackground)
            .padding({ left: AppSizes.smallGap, right: AppSizes.smallGap })
            .borderRadius(AppSizes.smallRadius)
        }
        .width(AppSizes.fullWidth)
        .alignItems(VerticalAlign.Center)

        Text(formatPrice(product.price))
          .fontSize(AppSizes.fontPrice)
          .fontWeight(FontWeight.Bold)
          .fontColor(product.isSold ? AppColors.textTertiary : AppColors.price)

        Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Start }) {
          Text(product.category)
            .fontSize(AppSizes.fontCaption)
            .fontColor(AppColors.primary)
            .padding({ left: AppSizes.smallGap, right: AppSizes.smallGap })
            .margin({ right: AppSizes.smallGap })
            .backgroundColor(AppColors.primaryLight)
            .borderRadius(AppSizes.smallRadius)

          if (product.condition.length > 0) {
            Text(product.condition)
              .fontSize(AppSizes.fontCaption)
              .fontColor(AppColors.textSecondary)
              .padding({ left: AppSizes.smallGap, right: AppSizes.smallGap })
              .margin({ right: AppSizes.smallGap })
              .backgroundColor(AppColors.inputBackground)
              .borderRadius(AppSizes.smallRadius)
          }

          if (product.isFreeShipping) {
            Text(AppStrings.freeShippingTag)
              .fontSize(AppSizes.fontCaption)
              .fontColor(AppColors.success)
              .padding({ left: AppSizes.smallGap, right: AppSizes.smallGap })
              .backgroundColor(AppColors.inputBackground)
              .borderRadius(AppSizes.smallRadius)
          }
        }
        .width(AppSizes.fullWidth)
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      Column({ space: AppSizes.smallGap }) {
        Button(AppStrings.edit)
          .height(AppSizes.chipHeight)
          .fontSize(AppSizes.fontCaption)
          .fontColor(AppColors.primary)
          .backgroundColor(AppColors.primaryLight)
          .borderRadius(AppSizes.pillRadius)
          .padding({ left: AppSizes.chipPadding, right: AppSizes.chipPadding })
          .onClick(() => {
            this.openEdit(product);
          })

        Button(product.isSold ? AppStrings.markAvailable : AppStrings.markSold)
          .height(AppSizes.chipHeight)
          .fontSize(AppSizes.fontCaption)
          .fontColor(product.isSold ? AppColors.success : AppColors.warning)
          .backgroundColor(AppColors.inputBackground)
          .borderRadius(AppSizes.pillRadius)
          .padding({ left: AppSizes.chipPadding, right: AppSizes.chipPadding })
          .onClick(() => {
            this.toggleSoldStatus(product);
          })
      }
      .alignItems(HorizontalAlign.Center)
    }
    .width(AppSizes.fullWidth)
    .padding(AppSizes.itemGap)
    .backgroundColor(AppColors.surface)
    .borderRadius(AppSizes.cardRadius)
    .alignItems(VerticalAlign.Center)
  }

  /** 加载中 */
  @Builder
  buildLoadingState() {
    Column({ space: AppSizes.smallGap }) {
      LoadingProgress()
        .width(AppSizes.loadingIndicatorSize)
        .height(AppSizes.loadingIndicatorSize)
        .color(AppColors.primary)

      Text(AppStrings.loading)
        .fontSize(AppSizes.fontBody)
        .fontColor(AppColors.textSecondary)
    }
    .width(AppSizes.fullWidth)
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center)
  }

  /** 加载失败 */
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
          this.loadProducts();
        })
    }
    .width(AppSizes.fullWidth)
    .layoutWeight(1)
    .padding(AppSizes.pagePadding)
    .justifyContent(FlexAlign.Center)
  }

  /** 空列表 */
  @Builder
  buildEmptyState() {
    Column() {
      Text(AppStrings.emptyMyProducts)
        .fontSize(AppSizes.fontBody)
        .fontColor(AppColors.textSecondary)
        .textAlign(TextAlign.Center)
    }
    .width(AppSizes.fullWidth)
    .layoutWeight(1)
    .padding(AppSizes.pagePadding)
    .justifyContent(FlexAlign.Center)
  }
}
