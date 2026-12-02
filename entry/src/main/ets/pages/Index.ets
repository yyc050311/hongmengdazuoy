import { common } from '@kit.AbilityKit';
import { http } from '@kit.NetworkKit';
import { router } from '@kit.ArkUI';
import {
  AppColors,
  AppConfig,
  AppImages,
  AppRoutes,
  AppSizes,
  AppStrings
} from '../common/Constants';
import { formatPrice, getProductImage } from '../common/ProductUtils';
import { RdbUtils } from '../database/RdbUtils';
import { Product, ProductIdParams } from '../model/Product';
import { ProductDetail } from './Detail';

/** 名言接口返回结构，只取页面需要的两个字段 */
interface QuoteResponse {
  hitokoto?: string;
  from?: string;
}

/**
 * 首页：商品浏览 + 今日寄语。
 *
 * 功能：
 * 1. 从 RelationalStore 查询商品；
 * 2. 支持关键词搜索 + 分类筛选，筛选条件由数据库执行；
 * 3. 支持网格/列表两种布局切换；
 * 4. 点击商品进入详情页，并通过路由参数传递 productId；
 * 5. 顶部通过 HTTP 请求第三方名言接口，失败时显示兜底文案。
 */
@Entry
@Component
struct Index {
  /** 当前展示的商品列表 */
  @State products: Product[] = [];
  /** 搜索框内容 */
  @State keyword: string = '';
  /** 当前选中的分类，“全部”表示不过滤 */
  @State selectedCategory: string = AppStrings.allCategories;
  /** true 显示 Grid，false 显示 List */
  @State isGridView: boolean = true;
  /** 商品加载状态 */
  @State isLoading: boolean = true;
  /** 商品加载失败提示 */
  @State errorMessage: string = '';
  /** 今日寄语 */
  @State quoteText: string = AppStrings.quoteFallback;
  @State quoteFrom: string = '';
  @State isQuoteLoading: boolean = false;

  /** 组件导航的页面栈，首页 → 商品详情使用 Navigation 跳转 */
  pageStack: NavPathStack = new NavPathStack();

  private rdbUtils: RdbUtils = RdbUtils.getInstance();
  /** 保存正在进行的网络请求，页面销毁时及时释放 */
  private quoteRequest: http.HttpRequest | null = null;
  /** 页面是否仍然存活，避免异步回调更新已销毁的页面 */
  private isActive: boolean = true;

  aboutToAppear(): void {
    this.isActive = true;
    // 商品列表在 onPageShow 中加载，这样从发布/编辑页返回时会自动刷新
    this.loadQuote();
  }

  onPageShow(): void {
    console.info('[CampusMarket] Index onPageShow');
    this.loadProducts();
  }

  aboutToDisappear(): void {
    this.isActive = false;
    if (this.quoteRequest !== null) {
      this.quoteRequest.destroy();
      this.quoteRequest = null;
    }
  }

  /**
   * 查询商品。
   * 页面可能先于 EntryAbility 的异步初始化执行，所以这里再 await 一次 init。
   */
  private async loadProducts(): Promise<void> {
    this.isLoading = true;
    this.errorMessage = '';
    try {
      const context: common.Context = getContext(this) as common.Context;
      await this.rdbUtils.init(context);

      let categoryFilter: string = '';
      if (this.selectedCategory !== AppStrings.allCategories) {
        categoryFilter = this.selectedCategory;
      }
      this.products = await this.rdbUtils.getProductsByFilter(this.keyword, categoryFilter);
      console.info(`[CampusMarket] loadProducts count=${this.products.length}`);
    } catch (error) {
      this.errorMessage = AppStrings.loadFailed;
      console.error(`[CampusMarket] 加载商品失败: ${JSON.stringify(error)}`);
    } finally {
      this.isLoading = false;
    }
  }

  /**
   * 请求第三方名言接口。
   * HarmonyOS 原生网络使用 @kit.NetworkKit 的 http，而不是浏览器环境的 fetch。
   * 该接口是免费的，不需要 API Key。
   */
  private async loadQuote(): Promise<void> {
    if (this.isQuoteLoading) {
      return;
    }
    this.isQuoteLoading = true;

    const request: http.HttpRequest = http.createHttp();
    this.quoteRequest = request;
    try {
      const response: http.HttpResponse = await request.request(AppConfig.quoteApiUrl, {
        method: http.RequestMethod.GET,
        connectTimeout: AppConfig.networkTimeout,
        readTimeout: AppConfig.networkTimeout,
        expectDataType: http.HttpDataType.STRING
      });
      if (!this.isActive) {
        return;
      }
      if (response.responseCode !== http.ResponseCode.OK) {
        this.useQuoteFallback();
        return;
      }

      const body: string = response.result as string;
      const quote: QuoteResponse = JSON.parse(body) as QuoteResponse;
      if (quote.hitokoto !== undefined && quote.hitokoto.length > 0) {
        this.quoteText = quote.hitokoto;
        this.quoteFrom = quote.from !== undefined ? quote.from : '';
      } else {
        this.useQuoteFallback();
      }
    } catch (error) {
      console.error(`获取名言失败: ${JSON.stringify(error)}`);
      if (this.isActive) {
        this.useQuoteFallback();
      }
    } finally {
      // 页面销毁时 aboutToDisappear 可能已经释放过该请求
      if (this.quoteRequest === request) {
        request.destroy();
        this.quoteRequest = null;
      }
      this.isQuoteLoading = false;
    }
  }

  /** 接口失败时使用本地兜底文案 */
  private useQuoteFallback(): void {
    this.quoteText = AppStrings.quoteFallback;
    this.quoteFrom = AppStrings.quoteFallbackSource;
  }

  /** 点击搜索按钮或键盘搜索键时触发 */
  private onSearch(): void {
    this.loadProducts();
  }

  /** 切换分类后重新查库 */
  private onCategoryClick(category: string): void {
    if (this.selectedCategory === category) {
      return;
    }
    this.selectedCategory = category;
    this.loadProducts();
  }

  /** 组件导航：把 productId 作为参数压入 NavPathStack，打开详情 NavDestination */
  private onProductClick(product: Product): void {
    const params: ProductIdParams = {
      productId: product.id
    };
    this.pageStack.pushPathByName(AppRoutes.productDetail, params);
  }

  /** Navigation 的目标页面映射 */
  @Builder
  pageMap(name: string) {
    if (name === AppRoutes.productDetail) {
      ProductDetail({ pageStack: this.pageStack })
    }
  }

  /** 统一处理路由跳转，失败时打印日志方便定位问题 */
  private async openPage(url: string, params: ProductIdParams | null = null): Promise<void> {
    try {
      if (params === null) {
        await router.pushUrl({ url: url });
      } else {
        await router.pushUrl({ url: url, params: params });
      }
    } catch (error) {
      console.error(`页面跳转失败: ${url}, ${JSON.stringify(error)}`);
    }
  }

  /** “全部” + 常量里的分类，供横向分类栏渲染 */
  private getCategoryOptions(): string[] {
    const options: string[] = [AppStrings.allCategories];
    AppStrings.categories.forEach((category: string) => {
      options.push(category);
    });
    return options;
  }

  /** 无数据时根据是否存在筛选条件显示不同文案 */
  private getEmptyText(): string {
    if (this.keyword.trim().length > 0 ||
      this.selectedCategory !== AppStrings.allCategories) {
      return AppStrings.emptySearchResult;
    }
    return AppStrings.emptyProducts;
  }

  build() {
    Navigation(this.pageStack) {
      this.buildHomeContent()
    }
    .hideTitleBar(true)
    .navDestination(this.pageMap)
    .mode(NavigationMode.Stack)
    .width(AppSizes.fullWidth)
    .height(AppSizes.fullHeight)
    .backgroundColor(AppColors.background)
  }

  /** 首页主体内容，外层由 Navigation 容器承载 */
  @Builder
  buildHomeContent() {
    Column() {
      this.buildHeader()
      this.buildQuoteCard()
      this.buildCategoryBar()

      if (this.isLoading) {
        this.buildLoadingState()
      } else if (this.errorMessage.length > 0) {
        this.buildErrorState()
      } else if (this.products.length === 0) {
        this.buildEmptyState()
      } else if (this.isGridView) {
        this.buildProductGrid()
      } else {
        this.buildProductList()
      }

      this.buildBottomBar()
    }
    .width(AppSizes.fullWidth)
    .height(AppSizes.fullHeight)
    .backgroundColor(AppColors.background)
  }

  /** 顶部：标题、视图切换、搜索框 */
  @Builder
  buildHeader() {
    Column({ space: AppSizes.smallGap }) {
      Row() {
        Text(AppStrings.homeTitle)
          .fontSize(AppSizes.fontHeadline)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppColors.textPrimary)

        Blank()

        Row({ space: AppSizes.tinyGap }) {
          Button(AppStrings.gridView)
            .height(AppSizes.chipHeight)
            .fontSize(AppSizes.fontBody)
            .fontColor(this.isGridView ? AppColors.textOnPrimary : AppColors.textSecondary)
            .backgroundColor(this.isGridView ? AppColors.primary : AppColors.transparent)
            .borderRadius(AppSizes.pillRadius)
            .padding({ left: AppSizes.chipPadding, right: AppSizes.chipPadding })
            .onClick(() => {
              this.isGridView = true;
            })

          Button(AppStrings.listView)
            .height(AppSizes.chipHeight)
            .fontSize(AppSizes.fontBody)
            .fontColor(this.isGridView ? AppColors.textSecondary : AppColors.textOnPrimary)
            .backgroundColor(this.isGridView ? AppColors.transparent : AppColors.primary)
            .borderRadius(AppSizes.pillRadius)
            .padding({ left: AppSizes.chipPadding, right: AppSizes.chipPadding })
            .onClick(() => {
              this.isGridView = false;
            })
        }
        .padding(AppSizes.tinyGap)
        .backgroundColor(AppColors.inputBackground)
        .borderRadius(AppSizes.pillRadius)
      }
      .width(AppSizes.fullWidth)
      .alignItems(VerticalAlign.Center)

      Row({ space: AppSizes.smallGap }) {
        TextInput({ placeholder: AppStrings.searchPlaceholder, text: this.keyword })
          .layoutWeight(1)
          .height(AppSizes.searchBarHeight)
          .fontSize(AppSizes.fontBody)
          .fontColor(AppColors.textPrimary)
          .placeholderColor(AppColors.textTertiary)
          .backgroundColor(AppColors.inputBackground)
          .borderRadius(AppSizes.pillRadius)
          .padding({ left: AppSizes.pagePadding, right: AppSizes.pagePadding })
          .enterKeyType(EnterKeyType.Search)
          .onChange((value: string) => {
            this.keyword = value;
          })
          .onSubmit(() => {
            this.onSearch();
          })

        Button(AppStrings.search)
          .width(AppSizes.searchButtonWidth)
          .height(AppSizes.searchBarHeight)
          .fontSize(AppSizes.fontBody)
          .fontWeight(FontWeight.Medium)
          .fontColor(AppColors.textOnPrimary)
          .backgroundColor(AppColors.primary)
          .borderRadius(AppSizes.pillRadius)
          .onClick(() => {
            this.onSearch();
          })
      }
      .width(AppSizes.fullWidth)
    }
    .width(AppSizes.fullWidth)
    .padding({
      left: AppSizes.pagePadding,
      right: AppSizes.pagePadding,
      top: AppSizes.smallGap,
      bottom: AppSizes.smallGap
    })
  }

  /** 顶部第三方名言卡片 */
  @Builder
  buildQuoteCard() {
    Column() {
      Row({ space: AppSizes.itemGap }) {
        Column({ space: AppSizes.tinyGap }) {
          Text(AppStrings.quoteTitle)
            .fontSize(AppSizes.fontCaption)
            .fontWeight(FontWeight.Medium)
            .fontColor(AppColors.primary)

          if (this.isQuoteLoading) {
            Text(AppStrings.quoteLoading)
              .fontSize(AppSizes.fontBody)
              .fontColor(AppColors.textSecondary)
          } else {
            Text(this.quoteText)
              .width(AppSizes.fullWidth)
              .fontSize(AppSizes.fontBody)
              .fontColor(AppColors.textPrimary)
              .maxLines(AppConfig.quoteMaxLines)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .textAlign(TextAlign.Start)

            if (this.quoteFrom.length > 0) {
              Text(AppStrings.quoteFromPrefix + this.quoteFrom)
                .fontSize(AppSizes.fontCaption)
                .fontColor(AppColors.textTertiary)
            }
          }
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)

        Button(AppStrings.quoteRefresh)
          .height(AppSizes.chipHeight)
          .fontSize(AppSizes.fontCaption)
          .fontColor(AppColors.primary)
          .backgroundColor(AppColors.transparent)
          .padding({ left: AppSizes.smallGap, right: AppSizes.smallGap })
          .enabled(!this.isQuoteLoading)
          .onClick(() => {
            this.loadQuote();
          })
      }
      .width(AppSizes.fullWidth)
      .padding(AppSizes.itemGap)
      .backgroundColor(AppColors.primaryLight)
      .borderRadius(AppSizes.cardRadius)
      .alignItems(VerticalAlign.Top)
    }
    .width(AppSizes.fullWidth)
    .padding({
      left: AppSizes.pagePadding,
      right: AppSizes.pagePadding,
      bottom: AppSizes.smallGap
    })
  }

  /** 横向分类筛选栏 */
  @Builder
  buildCategoryBar() {
    List({ space: AppSizes.smallGap }) {
      ForEach(this.getCategoryOptions(), (category: string) => {
        ListItem() {
          Button(category)
            .height(AppSizes.chipHeight)
            .fontSize(AppSizes.fontBody)
            .fontColor(this.selectedCategory === category ?
              AppColors.textOnPrimary : AppColors.textSecondary)
            .backgroundColor(this.selectedCategory === category ?
              AppColors.primary : AppColors.surface)
            .borderRadius(AppSizes.pillRadius)
            .padding({ left: AppSizes.chipPadding, right: AppSizes.chipPadding })
            .onClick(() => {
              this.onCategoryClick(category);
            })
        }
      }, (category: string) => category)
    }
    .width(AppSizes.fullWidth)
    .height(AppSizes.chipHeight)
    .listDirection(Axis.Horizontal)
    .scrollBar(BarState.Off)
    .padding({ left: AppSizes.pagePadding, right: AppSizes.pagePadding })
  }

  /** 网格视图：Grid + GridItem */
  @Builder
  buildProductGrid() {
    Grid() {
      ForEach(this.products, (product: Product) => {
        GridItem() {
          this.buildGridCard(product)
        }
        .onClick(() => {
          this.onProductClick(product);
        })
      }, (product: Product) => product.id.toString())
    }
    .width(AppSizes.fullWidth)
    .layoutWeight(1)
    .columnsTemplate(AppConfig.gridColumnsTemplate)
    .columnsGap(AppSizes.itemGap)
    .rowsGap(AppSizes.itemGap)
    .padding({
      left: AppSizes.pagePadding,
      right: AppSizes.pagePadding,
      top: AppSizes.smallGap,
      bottom: AppSizes.pagePadding
    })
    .scrollBar(BarState.Off)
  }

  /** 网格卡片 */
  @Builder
  buildGridCard(product: Product) {
    Column() {
      Stack({ alignContent: Alignment.TopEnd }) {
        Image(getProductImage(product.image))
          .width(AppSizes.fullWidth)
          .height(AppSizes.gridImageHeight)
          .objectFit(ImageFit.Cover)
          .alt(getProductImage(AppImages.defaultImage))

        if (product.isSold) {
          this.buildSoldBadge()
        }
      }
      .width(AppSizes.fullWidth)
      .height(AppSizes.gridImageHeight)

      Column({ space: AppSizes.smallGap }) {
        Text(product.title)
          .width(AppSizes.fullWidth)
          .height(AppSizes.gridTitleHeight)
          .fontSize(AppSizes.fontBody)
          .fontWeight(FontWeight.Medium)
          .fontColor(AppColors.textPrimary)
          .maxLines(AppConfig.productTitleMaxLines)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .textAlign(TextAlign.Start)

        Row() {
          Text(formatPrice(product.price))
            .fontSize(AppSizes.fontPrice)
            .fontWeight(FontWeight.Bold)
            .fontColor(product.isSold ? AppColors.textTertiary : AppColors.price)

          Blank()

          Text(product.category)
            .fontSize(AppSizes.fontCaption)
            .fontColor(AppColors.primary)
            .padding({ left: AppSizes.smallGap, right: AppSizes.smallGap })
            .backgroundColor(AppColors.primaryLight)
            .borderRadius(AppSizes.smallRadius)
            .maxLines(AppConfig.singleLineMaxLines)
        }
        .width(AppSizes.fullWidth)
        .alignItems(VerticalAlign.Center)
      }
      .width(AppSizes.fullWidth)
      .padding(AppSizes.itemGap)
      .alignItems(HorizontalAlign.Start)
    }
    .width(AppSizes.fullWidth)
    .backgroundColor(AppColors.surface)
    .borderRadius(AppSizes.cardRadius)
    .clip(true)
  }

  /** 列表视图：List + ListItem */
  @Builder
  buildProductList() {
    List({ space: AppSizes.itemGap }) {
      ForEach(this.products, (product: Product) => {
        ListItem() {
          this.buildListCard(product)
        }
        .onClick(() => {
          this.onProductClick(product);
        })
      }, (product: Product) => product.id.toString())
    }
    .width(AppSizes.fullWidth)
    .layoutWeight(1)
    .padding({
      left: AppSizes.pagePadding,
      right: AppSizes.pagePadding,
      top: AppSizes.smallGap,
      bottom: AppSizes.pagePadding
    })
    .scrollBar(BarState.Off)
  }

  /** 列表行卡片 */
  @Builder
  buildListCard(product: Product) {
    Row({ space: AppSizes.itemGap }) {
      Stack({ alignContent: Alignment.TopEnd }) {
        Image(getProductImage(product.image))
          .width(AppSizes.listImageSize)
          .height(AppSizes.listImageSize)
          .objectFit(ImageFit.Cover)
          .borderRadius(AppSizes.smallRadius)
          .alt(getProductImage(AppImages.defaultImage))

        if (product.isSold) {
          this.buildSoldBadge()
        }
      }
      .width(AppSizes.listImageSize)
      .height(AppSizes.listImageSize)

      Column({ space: AppSizes.tinyGap }) {
        Text(product.title)
          .width(AppSizes.fullWidth)
          .fontSize(AppSizes.fontSubtitle)
          .fontWeight(FontWeight.Medium)
          .fontColor(AppColors.textPrimary)
          .maxLines(AppConfig.productTitleMaxLines)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .textAlign(TextAlign.Start)

        Text(product.description.length > 0 ? product.description : AppStrings.noDescription)
          .width(AppSizes.fullWidth)
          .fontSize(AppSizes.fontCaption)
          .fontColor(AppColors.textTertiary)
          .maxLines(AppConfig.descriptionMaxLines)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .textAlign(TextAlign.Start)

        Blank()

        Row() {
          Text(formatPrice(product.price))
            .fontSize(AppSizes.fontPrice)
            .fontWeight(FontWeight.Bold)
            .fontColor(product.isSold ? AppColors.textTertiary : AppColors.price)

          Blank()

          Text(product.category)
            .fontSize(AppSizes.fontCaption)
            .fontColor(AppColors.primary)
            .padding({ left: AppSizes.smallGap, right: AppSizes.smallGap })
            .backgroundColor(AppColors.primaryLight)
            .borderRadius(AppSizes.smallRadius)
            .maxLines(AppConfig.singleLineMaxLines)
        }
        .width(AppSizes.fullWidth)
        .alignItems(VerticalAlign.Center)
      }
      .layoutWeight(1)
      .height(AppSizes.listImageSize)
      .alignItems(HorizontalAlign.Start)
    }
    .width(AppSizes.fullWidth)
    .padding(AppSizes.itemGap)
    .backgroundColor(AppColors.surface)
    .borderRadius(AppSizes.cardRadius)
    .alignItems(VerticalAlign.Top)
  }

  /** 已售出角标，网格和列表共用 */
  @Builder
  buildSoldBadge() {
    Text(AppStrings.sold)
      .fontSize(AppSizes.fontCaption)
      .fontColor(AppColors.soldTagText)
      .backgroundColor(AppColors.soldTagBackground)
      .padding({
        left: AppSizes.smallGap,
        right: AppSizes.smallGap,
        top: AppSizes.tinyGap,
        bottom: AppSizes.tinyGap
      })
      .borderRadius(AppSizes.smallRadius)
      .margin({ top: AppSizes.smallGap, right: AppSizes.smallGap })
  }

  /** 底部操作栏：我的发布、发布闲置 */
  @Builder
  buildBottomBar() {
    Row({ space: AppSizes.itemGap }) {
      Button(AppStrings.myProductsTitle)
        .layoutWeight(1)
        .height(AppSizes.buttonHeight)
        .fontSize(AppSizes.fontBody)
        .fontColor(AppColors.primary)
        .backgroundColor(AppColors.primaryLight)
        .borderRadius(AppSizes.pillRadius)
        .onClick(() => {
          this.openPage(AppRoutes.myPublish);
        })

      Button(AppStrings.publish)
        .layoutWeight(1)
        .height(AppSizes.buttonHeight)
        .fontSize(AppSizes.fontBody)
        .fontColor(AppColors.textOnPrimary)
        .backgroundColor(AppColors.primary)
        .borderRadius(AppSizes.pillRadius)
        .onClick(() => {
          this.openPage(AppRoutes.publish);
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
    Column({ space: AppSizes.smallGap }) {
      Text(this.getEmptyText())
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
