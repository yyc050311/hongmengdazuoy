import { common } from '@kit.AbilityKit';
import { promptAction, router } from '@kit.ArkUI';
import { AppColors, AppConfig, AppImages, AppRoutes, AppSizes, AppStrings } from '../common/Constants';
import { formatPrice, getProductImage } from '../common/ProductUtils';
import { PageHeader } from '../components/PageHeader';
import { RdbUtils } from '../database/RdbUtils';
import { Product, ProductIdParams } from '../model/Product';

/**
 * 我的发布页。
 * 查询当前卖家的商品，支持长按删除和跳转编辑页。
 *
 * 【录屏讲解点】
 * - onPageShow / refreshAfterWrite：写后延迟刷新，避开 RDB 旧快照；
 * - loadProducts：按 sellerName 查询并统计在售/已售；
 * - openEdit：Router 带 productId 跳转；
 * - showDeleteDialog / deleteProduct：AlertDialog 二次确认后删除；
 * - toggleSoldStatus：只更新 isSold 单列。
 */
@Entry
@Component
struct MyPublish {
  @State products: Product[] = [];
  @State isLoading: boolean = true;
  @State errorMessage: string = '';
  @State totalCount: number = 0;
  @State onSaleCount: number = 0;
  @State soldCount: number = 0;
  /** 当前列表筛选：全部 / 在售 / 已售 */
  @State statusFilter: string = AppConfig.statusFilterAll;
  /** 正在执行删除/上下架的商品 id，0 表示空闲，用于防止重复点击 */
  @State processingProductId: number = 0;

  private rdbUtils: RdbUtils = RdbUtils.getInstance();
  /** 页面是否存活，避免延时刷新在页面销毁后继续执行 */
  private isActive: boolean = true;
  /** 查询序号，只采用最后一次查询结果 */
  private loadSequence: number = 0;

  aboutToAppear(): void {
    this.isActive = true;
  }

  aboutToDisappear(): void {
    this.isActive = false;
  }

  /**
   * 【讲解点】页面每次显示都会触发 onPageShow：
   * 从发布页/编辑页返回时也会触发，因此列表能自动拿到最新数据。
   */
  onPageShow(): void {
    console.info('[CampusMarket] MyPublish onPageShow');
    this.refreshAfterWrite();
  }

  /**
   * 【讲解点】写后延迟刷新：
   * RelationalStore 写连接提交后，读连接极短时间内可能仍是旧快照；
   * 所以先显示加载态，setTimeout 等待 rdbRefreshDelay 毫秒再查询。
   */
  private refreshAfterWrite(): void {
    this.isLoading = true;
    setTimeout(() => {
      if (this.isActive) {
        this.loadProducts();
      }
    }, AppConfig.rdbRefreshDelay);
  }

  /**
   * 【讲解点】查询“我”发布的商品：
   * getProductsBySeller 内部按 sellerName 过滤并按发布时间倒序；
   * 查询完成后调用 updateSummaryCounts 同步统计数字。
   */
  private async loadProducts(): Promise<void> {
    const requestId: number = ++this.loadSequence;
    this.isLoading = true;
    this.errorMessage = '';
    try {
      const context: common.Context = getContext(this) as common.Context;
      await this.rdbUtils.init(context);
      const products: Product[] =
        await this.rdbUtils.getProductsBySeller(AppConfig.defaultSellerName);
      if (!this.isActive || requestId !== this.loadSequence) {
        return;
      }
      this.products = products;
      this.updateSummaryCounts();
      console.info(`[CampusMarket] MyPublish loadProducts count=${this.products.length}`);
    } catch (error) {
      if (!this.isActive || requestId !== this.loadSequence) {
        return;
      }
      this.errorMessage = AppStrings.loadFailed;
      console.error(`[CampusMarket] 加载我的发布失败: ${JSON.stringify(error)}`);
    } finally {
      if (this.isActive && requestId === this.loadSequence) {
        this.isLoading = false;
      }
    }
  }

  /**
   * 【讲解点】Router 带参跳转：
   * 把 productId 放进 params，编辑页用 router.getParams() 读取。
   */
  private async openEdit(product: Product): Promise<void> {
    if (this.processingProductId !== 0) {
      return;
    }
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

  /** 去发布一件新闲置 */
  private async openPublish(): Promise<void> {
    if (this.processingProductId !== 0) {
      return;
    }
    try {
      await router.pushUrl({ url: AppRoutes.publish });
    } catch (error) {
      console.error(`打开发布页失败: ${JSON.stringify(error)}`);
    }
  }

  /**
   * 【讲解点】统计数字单独用 @State 保存：
   * 遍历 products 统计在售/已售，避免在 build 中重复计算，
   * 也保证概览卡和列表在同一次数据更新中一起刷新。
   */
  private updateSummaryCounts(): void {
    let onSale: number = 0;
    let sold: number = 0;
    this.products.forEach((product: Product) => {
      if (product.isSold) {
        sold++;
      } else {
        onSale++;
      }
    });
    this.totalCount = this.products.length;
    this.onSaleCount = onSale;
    this.soldCount = sold;
  }

  /** 根据顶部统计筛选返回当前要展示的商品 */
  private getFilteredProducts(): Product[] {
    if (this.statusFilter === AppConfig.statusFilterOnSale) {
      return this.products.filter((product: Product) => !product.isSold);
    }
    if (this.statusFilter === AppConfig.statusFilterSold) {
      return this.products.filter((product: Product) => product.isSold);
    }
    return this.products;
  }

  /** 筛选结果为空时的提示文案 */
  private getFilteredEmptyText(): string {
    if (this.statusFilter === AppConfig.statusFilterSold) {
      return AppStrings.emptyFilteredSold;
    }
    if (this.statusFilter === AppConfig.statusFilterOnSale) {
      return AppStrings.emptyFilteredOnSale;
    }
    return AppStrings.emptyMyProducts;
  }

  /**
   * 【讲解点】AlertDialog 二次确认：
   * primaryButton 为取消，secondaryButton 才真正调用 deleteProduct；
   * 删除是不可逆操作，必须让用户确认。
   */
  private showDeleteDialog(product: Product): void {
    if (this.processingProductId !== 0) {
      return;
    }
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

  /**
   * 【讲解点】删除流程：
   * await deleteProduct(id) 执行 DELETE，成功后 Toast 并 refreshAfterWrite。
   */
  private async deleteProduct(id: number): Promise<void> {
    if (this.processingProductId !== 0) {
      return;
    }
    this.processingProductId = id;
    try {
      const context: common.Context = getContext(this) as common.Context;
      await this.rdbUtils.init(context);
      const rows: number = await this.rdbUtils.deleteProduct(id);
      if (rows <= 0) {
        promptAction.showToast({ message: AppStrings.operationFailed });
        return;
      }
      promptAction.showToast({ message: AppStrings.deleteSuccess });
      this.refreshAfterWrite();
    } catch (error) {
      console.error(`删除商品失败: ${JSON.stringify(error)}`);
      promptAction.showToast({ message: AppStrings.operationFailed });
    } finally {
      this.processingProductId = 0;
    }
  }

  /**
   * 【讲解点】标记已售/重新上架：
   * 只调用 updateSoldStatus 更新 isSold 一列，不改其他字段；
   * 按钮文字和颜色由 product.isSold 条件表达式决定。
   */
  private async toggleSoldStatus(product: Product): Promise<void> {
    if (this.processingProductId !== 0) {
      return;
    }
    this.processingProductId = product.id;
    try {
      const context: common.Context = getContext(this) as common.Context;
      await this.rdbUtils.init(context);
      const rows: number =
        await this.rdbUtils.updateSoldStatus(product.id, !product.isSold);
      if (rows <= 0) {
        promptAction.showToast({ message: AppStrings.operationFailed });
        return;
      }
      promptAction.showToast({ message: AppStrings.statusUpdated });
      this.refreshAfterWrite();
    } catch (error) {
      console.error(`更新商品状态失败: ${JSON.stringify(error)}`);
      promptAction.showToast({ message: AppStrings.operationFailed });
    } finally {
      this.processingProductId = 0;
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

      if (this.isLoading) {
        this.buildLoadingState()
      } else if (this.errorMessage.length > 0) {
        this.buildErrorState()
      } else {
        Column() {
          Column() {
            this.buildSummaryCard()
          }
          .width(AppSizes.fullWidth)
          .padding({
            left: AppSizes.pagePadding,
            right: AppSizes.pagePadding,
            top: AppSizes.smallGap,
            bottom: AppSizes.smallGap
          })

          if (this.products.length === 0) {
            this.buildEmptyState()
          } else if (this.getFilteredProducts().length === 0) {
            this.buildFilteredEmptyState()
          } else {
            this.buildProductList()
          }
        }
        .width(AppSizes.fullWidth)
        .layoutWeight(1)
      }
    }
    .width(AppSizes.fullWidth)
    .height(AppSizes.fullHeight)
    .backgroundColor(AppColors.background)
  }

  /** 顶部概览卡片：数量统计 + 发布入口 */
  @Builder
  buildSummaryCard() {
    Column({ space: AppSizes.smallGap }) {
      Row() {
        this.buildSummaryStat(this.totalCount, AppStrings.summaryAll, AppColors.primary,
          AppConfig.statusFilterAll)
        this.buildSummaryStat(this.onSaleCount, AppStrings.summaryOnSale, AppColors.success,
          AppConfig.statusFilterOnSale)
        this.buildSummaryStat(this.soldCount, AppStrings.summarySold, AppColors.textSecondary,
          AppConfig.statusFilterSold)

        Button(AppStrings.publish)
          .height(AppSizes.actionButtonHeight)
          .fontSize(AppSizes.fontCaption)
          .fontWeight(FontWeight.Medium)
          .fontColor(AppColors.textOnPrimary)
          .backgroundColor(AppColors.primary)
          .borderRadius(AppSizes.pillRadius)
          .padding({ left: AppSizes.chipPadding, right: AppSizes.chipPadding })
          .onClick(() => {
            this.openPublish();
          })
      }
      .width(AppSizes.fullWidth)
      .alignItems(VerticalAlign.Center)

      Text(AppStrings.manageHint)
        .fontSize(AppSizes.fontCaption)
        .fontColor(AppColors.textTertiary)
    }
    .width(AppSizes.fullWidth)
    .padding(AppSizes.itemGap)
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
  }

  /** 概览数字：点击后按“全部 / 在售 / 已售”筛选下方列表 */
  @Builder
  buildSummaryStat(value: number, label: string, color: string, filter: string) {
    Column({ space: AppSizes.tinyGap }) {
      Text(value.toString())
        .fontSize(AppSizes.fontSummaryNumber)
        .fontWeight(FontWeight.Bold)
        .fontColor(color)

      Text(label)
        .fontSize(AppSizes.fontCaption)
        .fontColor(this.statusFilter === filter ?
          AppColors.textPrimary : AppColors.textTertiary)
    }
    .layoutWeight(1)
    .padding({
      left: AppSizes.tinyGap,
      right: AppSizes.tinyGap,
      top: AppSizes.smallGap,
      bottom: AppSizes.smallGap
    })
    .backgroundColor(this.statusFilter === filter ?
      AppColors.inputBackground : AppColors.transparent)
    .borderRadius(AppSizes.smallRadius)
    .alignItems(HorizontalAlign.Start)
    .onClick(() => {
      this.statusFilter = filter;
    })
  }

  /** 商品卡片上的小标签 */
  @Builder
  buildTag(text: string, textColor: string, backgroundColor: string) {
    Text(text)
      .fontSize(AppSizes.fontCaption)
      .fontWeight(FontWeight.Medium)
      .fontColor(textColor)
      .padding({ left: AppSizes.smallGap, right: AppSizes.smallGap })
      .backgroundColor(backgroundColor)
      .borderRadius(AppSizes.smallRadius)
      .margin({ right: AppSizes.tinyGap, bottom: AppSizes.tinyGap })
      .maxLines(AppConfig.singleLineMaxLines)
      .textOverflow({ overflow: TextOverflow.Ellipsis })
  }

  /**
   * 【讲解点】List + ListItem + ForEach：
   * key 使用 product.id，保证增删后列表正确复用；
   * ListItem 绑定 LongPressGesture，长按弹出删除确认框。
   */
  @Builder
  buildProductList() {
    List({ space: AppSizes.itemGap }) {
      ForEach(this.getFilteredProducts(), (product: Product) => {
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

  /** 单条商品卡片：图片、信息、状态和三个可执行操作 */
  @Builder
  buildProductRow(product: Product) {
    Column({ space: AppSizes.smallGap }) {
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
              .fontWeight(FontWeight.Medium)
              .fontColor(product.isSold ? AppColors.soldTagText : AppColors.success)
              .backgroundColor(product.isSold ?
                AppColors.soldTagBackground : AppColors.successLight)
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
            this.buildTag(product.category, AppColors.primary, AppColors.primaryLight)
            if (product.condition.length > 0) {
              this.buildTag(product.condition, AppColors.textSecondary, AppColors.inputBackground)
            }
            if (product.isFreeShipping) {
              this.buildTag(AppStrings.freeShippingTag, AppColors.success, AppColors.successLight)
            }
          }
          .width(AppSizes.fullWidth)
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
      }
      .width(AppSizes.fullWidth)
      .alignItems(VerticalAlign.Top)

      Divider()
        .color(AppColors.divider)
        .strokeWidth(AppSizes.borderWidth)

      Row({ space: AppSizes.smallGap }) {
        Button(AppStrings.edit)
          .layoutWeight(1)
          .height(AppSizes.actionButtonHeight)
          .fontSize(AppSizes.fontCaption)
          .fontWeight(FontWeight.Medium)
          .fontColor(AppColors.primary)
          .backgroundColor(AppColors.primaryLight)
          .borderRadius(AppSizes.pillRadius)
          .enabled(this.processingProductId === 0)
          .onClick(() => {
            this.openEdit(product);
          })

        Button(product.isSold ? AppStrings.markAvailable : AppStrings.markSold)
          .layoutWeight(1)
          .height(AppSizes.actionButtonHeight)
          .fontSize(AppSizes.fontCaption)
          .fontWeight(FontWeight.Medium)
          .fontColor(product.isSold ? AppColors.success : AppColors.warning)
          .backgroundColor(product.isSold ? AppColors.successLight : AppColors.warningLight)
          .borderRadius(AppSizes.pillRadius)
          .enabled(this.processingProductId === 0)
          .onClick(() => {
            this.toggleSoldStatus(product);
          })

        Button(AppStrings.delete)
          .layoutWeight(1)
          .height(AppSizes.actionButtonHeight)
          .fontSize(AppSizes.fontCaption)
          .fontWeight(FontWeight.Medium)
          .fontColor(AppColors.danger)
          .backgroundColor(AppColors.dangerLight)
          .borderRadius(AppSizes.pillRadius)
          .enabled(this.processingProductId === 0)
          .onClick(() => {
            this.showDeleteDialog(product);
          })
      }
      .width(AppSizes.fullWidth)
    }
    .width(AppSizes.fullWidth)
    .padding(AppSizes.itemGap)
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

  /** 状态筛选没有结果时的空态 */
  @Builder
  buildFilteredEmptyState() {
    Column({ space: AppSizes.itemGap }) {
      Image(getProductImage(AppImages.defaultImage))
        .width(AppSizes.emptyImageSize)
        .height(AppSizes.emptyImageSize)
        .objectFit(ImageFit.Contain)
        .opacity(AppSizes.opacityMuted)

      Text(this.getFilteredEmptyText())
        .fontSize(AppSizes.fontSubtitle)
        .fontWeight(FontWeight.Medium)
        .fontColor(AppColors.textPrimary)
        .textAlign(TextAlign.Center)

      Button(AppStrings.viewAll)
        .height(AppSizes.buttonHeight)
        .fontSize(AppSizes.fontBody)
        .fontWeight(FontWeight.Medium)
        .fontColor(AppColors.textOnPrimary)
        .backgroundColor(AppColors.primary)
        .borderRadius(AppSizes.pillRadius)
        .padding({ left: AppSizes.sectionGap, right: AppSizes.sectionGap })
        .onClick(() => {
          this.statusFilter = AppConfig.statusFilterAll;
        })
    }
    .width(AppSizes.fullWidth)
    .layoutWeight(1)
    .padding(AppSizes.pagePadding)
    .justifyContent(FlexAlign.Center)
  }

  /** 空列表：引导去发布 */
  @Builder
  buildEmptyState() {
    Column({ space: AppSizes.itemGap }) {
      Image(getProductImage(AppImages.defaultImage))
        .width(AppSizes.emptyImageSize)
        .height(AppSizes.emptyImageSize)
        .objectFit(ImageFit.Contain)
        .opacity(AppSizes.opacityMuted)

      Text(AppStrings.emptyMyProducts)
        .fontSize(AppSizes.fontSubtitle)
        .fontWeight(FontWeight.Medium)
        .fontColor(AppColors.textPrimary)
        .textAlign(TextAlign.Center)

      Text(AppStrings.emptyMyHint)
        .fontSize(AppSizes.fontCaption)
        .fontColor(AppColors.textTertiary)
        .textAlign(TextAlign.Center)

      Button(AppStrings.goPublish)
        .height(AppSizes.buttonHeight)
        .fontSize(AppSizes.fontBody)
        .fontWeight(FontWeight.Medium)
        .fontColor(AppColors.textOnPrimary)
        .backgroundColor(AppColors.primary)
        .borderRadius(AppSizes.pillRadius)
        .padding({ left: AppSizes.sectionGap, right: AppSizes.sectionGap })
        .onClick(() => {
          this.openPublish();
        })
    }
    .width(AppSizes.fullWidth)
    .layoutWeight(1)
    .padding(AppSizes.pagePadding)
    .justifyContent(FlexAlign.Center)
  }
}
