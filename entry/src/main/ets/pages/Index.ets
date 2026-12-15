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

/** 首页排序选项：value 传给数据库层，label 显示在界面上 */
interface SortOption {
  value: string;
  label: string;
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
 *
 * 【录屏讲解点】
 * - loadProducts + getProductsByFilter：首页查库、关键词和分类筛选；
 * - buildProductGrid + buildProductList：Grid 与 List 两种商品布局；
 * - onProductClick + pageMap：Navigation + NavPathStack 带参组件导航；
 * - openPage：Router 页面路由；
 * - loadQuote：Network Kit 请求、异常处理和本地兜底。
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
  /** 当前排序方式，默认最新发布 */
  @State sortType: string = AppConfig.sortLatest;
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
  /** 查询序号：快速连续切换筛选/排序时，只采用最后一次查询结果 */
  private loadSequence: number = 0;

  aboutToAppear(): void {
    this.isActive = true;
    // 商品列表在 onPageShow 中加载，这样从发布/编辑页返回时会自动刷新
    this.loadQuote();
  }

  onPageShow(): void {
    console.info('[CampusMarket] Index onPageShow');
    this.loadProducts();
  }

  /**
   * 【讲解点】页面生命周期：离开页面时释放正在进行的网络请求，
   * 并用 isActive 防止异步回调更新已经销毁的页面。
   */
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
    const requestId: number = ++this.loadSequence;
    this.isLoading = true;
    this.errorMessage = '';
    try {
      // 【讲解点】页面自己初始化数据库，避免依赖 EntryAbility 的异步初始化时序。
      const context: common.Context = getContext(this) as common.Context;
      await this.rdbUtils.init(context);

      // 【讲解点】“全部”表示不过滤，其他分类作为数据库 equalTo 条件传入。
      let categoryFilter: string = '';
      if (this.selectedCategory !== AppStrings.allCategories) {
        categoryFilter = this.selectedCategory;
      }
      // 【讲解点】关键词 LIKE + 分类 equalTo + 排序，由 RdbUtils 统一执行。
      const products: Product[] = await this.rdbUtils.getProductsByFilter(
        this.keyword, categoryFilter, this.sortType);
      // 只有最后一次查询才能更新页面，避免旧请求覆盖新结果
      if (requestId !== this.loadSequence) {
        return;
      }
      this.products = products;
      console.info(`[CampusMarket] loadProducts count=${this.products.length}`);
    } catch (error) {
      if (requestId !== this.loadSequence) {
        return;
      }
      this.errorMessage = AppStrings.loadFailed;
      console.error(`[CampusMarket] 加载商品失败: ${JSON.stringify(error)}`);
    } finally {
      if (requestId === this.loadSequence) {
        this.isLoading = false;
      }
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
      // 【讲解点】HarmonyOS 原生网络请求使用 Network Kit 的 http，不是浏览器 fetch。
      // 这里设置 5 秒超时，避免接口异常时页面一直等待。
      const response: http.HttpResponse = await request.request(AppConfig.quoteApiUrl, {
        method: http.RequestMethod.GET,
        connectTimeout: AppConfig.networkTimeout,
        readTimeout: AppConfig.networkTimeout,
        expectDataType: http.HttpDataType.STRING
      });
      if (!this.isActive) {
        return;
      }
      // 【讲解点】状态码不是 200 时不信任响应体，直接走本地兜底。
      if (response.responseCode !== http.ResponseCode.OK) {
        this.useQuoteFallback();
        return;
      }

      // 【讲解点】只取名言和来源两个字段，解析失败会被 catch 捕获。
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
      // 【讲解点】网络请求对象用完必须销毁；如果页面已销毁则不重复销毁。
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

  /** 清空搜索框并恢复当前分类下的全部商品 */
  private clearKeyword(): void {
    if (this.keyword.length === 0) {
      return;
    }
    this.keyword = '';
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

  /** 首页可选的排序方式 */
  private getSortOptions(): SortOption[] {
    return [
      { value: AppConfig.sortLatest, label: AppStrings.sortLatest },
      { value: AppConfig.sortPriceAsc, label: AppStrings.sortPriceAsc },
      { value: AppConfig.sortPriceDesc, label: AppStrings.sortPriceDesc }
    ];
  }

  /** 切换排序方式后重新查库 */
  private onSortClick(sortType: string): void {
    if (this.sortType === sortType) {
      return;
    }
    this.sortType = sortType;
    this.loadProducts();
  }

  /**
   * 【讲解点】组件导航：
   * 把 productId 包装成 ProductIdParams，通过 NavPathStack 推入详情页；
   * 参数不是全局变量，详情页会从 Navigation 上下文中读取。
   */
  private onProductClick(product: Product): void {
    const params: ProductIdParams = {
      productId: product.id
    };
    this.pageStack.pushPathByName(AppRoutes.productDetail, params);
  }

  /**
   * 【讲解点】Navigation 页面映射：
   * 路由名 productDetail 对应 ProductDetail 这个 NavDestination 组件。
   */
  @Builder
  pageMap(name: string) {
    if (name === AppRoutes.productDetail) {
      ProductDetail({ pageStack: this.pageStack })
    }
  }

  /**
   * 【讲解点】Router 页面路由：
   * 发布、我的发布、编辑仍使用 Router；和上面的 Navigation 形成对比。
   */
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

  /** 是否存在搜索词或分类筛选 */
  private hasActiveFilters(): boolean {
    return this.keyword.trim().length > 0 ||
      this.selectedCategory !== AppStrings.allCategories;
  }

  /** 无数据时根据是否存在筛选条件显示不同文案 */
  private getEmptyText(): string {
    if (this.hasActiveFilters()) {
      return AppStrings.emptySearchResult;
    }
    return AppStrings.emptyProducts;
  }

  /** 清除关键词和分类筛选，恢复全部商品 */
  private clearFilters(): void {
    this.keyword = '';
    this.selectedCategory = AppStrings.allCategories;
    this.loadProducts();
  }

  /** 空态直接去发布 */
  private openPublish(): void {
    this.openPage(AppRoutes.publish);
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

  /**
   * 【讲解点】首页整体布局顺序：
   * Hero → 名言卡 → 分类栏 → 推荐标题 → 商品视图 → 悬浮底部栏。
   * 外层 Navigation 只负责组件导航，不改变首页本身的布局。
   */
  @Builder
  buildHomeContent() {
    Column() {
      this.buildHeroHeader()
      this.buildQuoteCard()
      this.buildCategoryBar()
      if (this.hasActiveFilters()) {
        this.buildActiveFilterBar()
      }
      this.buildSortBar()
      this.buildSectionHeader()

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

  /**
   * 【讲解点】首页 Hero 和搜索：
   * 渐变背景、标题、副标题来自 Constants；TextInput 负责关键词输入，
   * 搜索按钮和键盘搜索键都调用 onSearch，最终由 loadProducts 查库。
   */
  @Builder
  buildHeroHeader() {
    Column({ space: AppSizes.sectionGap }) {
      Column({ space: AppSizes.tinyGap }) {
        Text(AppStrings.homeTitle)
          .fontSize(AppSizes.fontHero)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppColors.textOnPrimary)

        Text(AppStrings.homeSubtitle)
          .fontSize(AppSizes.fontHeroSubtitle)
          .fontColor(AppColors.textOnPrimary)
          .opacity(AppSizes.opacityMuted)
      }
      .width(AppSizes.fullWidth)
      .alignItems(HorizontalAlign.Start)

      Row({ space: AppSizes.smallGap }) {
        Stack({ alignContent: Alignment.End }) {
          TextInput({ placeholder: AppStrings.searchPlaceholder, text: this.keyword })
            .width(AppSizes.fullWidth)
            .height(AppSizes.searchBarHeight)
            .fontSize(AppSizes.fontBody)
            .fontColor(AppColors.textPrimary)
            .placeholderColor(AppColors.textTertiary)
            .backgroundColor(AppColors.surface)
            .borderRadius(AppSizes.pillRadius)
            .padding({
              left: AppSizes.pagePadding,
              right: this.keyword.length > 0 ?
                AppSizes.searchClearButtonSize + AppSizes.smallGap : AppSizes.pagePadding
            })
            .enterKeyType(EnterKeyType.Search)
            .onChange((value: string) => {
              this.keyword = value;
            })
            .onSubmit(() => {
              this.onSearch();
            })

          if (this.keyword.length > 0) {
            Button(AppStrings.clearSymbol)
              .width(AppSizes.searchClearButtonSize)
              .height(AppSizes.searchClearButtonSize)
              .fontSize(AppSizes.fontSubtitle)
              .fontColor(AppColors.textTertiary)
              .backgroundColor(AppColors.inputBackground)
              .borderRadius(AppSizes.searchClearButtonSize / 2)
              .padding(0)
              .margin({ right: AppSizes.tinyGap })
              .onClick(() => {
                this.clearKeyword();
              })
          }
        }
        .layoutWeight(1)
        .height(AppSizes.searchBarHeight)

        Button(AppStrings.search)
          .width(AppSizes.searchButtonWidth)
          .height(AppSizes.searchBarHeight)
          .fontSize(AppSizes.fontBody)
          .fontWeight(FontWeight.Medium)
          .fontColor(AppColors.textOnPrimary)
          .backgroundColor(AppColors.primaryDeep)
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
      top: AppSizes.pagePadding,
      bottom: AppSizes.sectionGap
    })
    .linearGradient({
      angle: 135,
      colors: [
        [AppColors.primaryGradientStart, 0.0],
        [AppColors.primaryGradientEnd, 1.0]
      ]
    })
    .borderRadius({
      bottomLeft: AppSizes.heroRadius,
      bottomRight: AppSizes.heroRadius
    })
    .shadow({
      radius: AppSizes.cardShadowRadius,
      color: AppColors.shadowStrong,
      offsetX: 0,
      offsetY: AppSizes.cardShadowOffsetY
    })
  }

  /**
   * 排序栏：最新发布 / 价格从低到高 / 价格从高到低。
   * 点击后把排序值传给 RdbUtils，由数据库 ORDER BY 完成排序。
   */
  @Builder
  buildSortBar() {
    Row({ space: AppSizes.smallGap }) {
      Text(AppStrings.sortLabel)
        .fontSize(AppSizes.fontCaption)
        .fontColor(AppColors.textTertiary)

      ForEach(this.getSortOptions(), (option: SortOption) => {
        Button(option.label)
          .height(AppSizes.compactButtonHeight)
          .fontSize(AppSizes.fontCaption)
          .fontWeight(FontWeight.Medium)
          .fontColor(this.sortType === option.value ?
            AppColors.primary : AppColors.textSecondary)
          .backgroundColor(this.sortType === option.value ?
            AppColors.primaryLight : AppColors.transparent)
          .borderRadius(AppSizes.pillRadius)
          .padding({ left: AppSizes.smallGap, right: AppSizes.smallGap })
          .onClick(() => {
            this.onSortClick(option.value);
          })
      }, (option: SortOption) => option.value)
    }
    .width(AppSizes.fullWidth)
    .padding({
      left: AppSizes.pagePadding,
      right: AppSizes.pagePadding,
      top: AppSizes.tinyGap,
      bottom: AppSizes.tinyGap
    })
    .alignItems(VerticalAlign.Center)
  }

  /**
   * 【讲解点】推荐区标题和视图切换：
   * isGridView 控制下方渲染 Grid 还是 List；切换只改变渲染分支，
   * 不会重新查询数据库，因此同一份 products 数据可以复用。
   */
  @Builder
  buildSectionHeader() {
    Row() {
      Column({ space: AppSizes.tinyGap }) {
        Text(AppStrings.recommendTitle)
          .fontSize(AppSizes.fontSection)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppColors.textPrimary)

        if (!this.isLoading && this.errorMessage.length === 0 && this.products.length > 0) {
          Text(AppStrings.productCountPrefix + this.products.length + AppStrings.productCountSuffix)
            .fontSize(AppSizes.fontCaption)
            .fontColor(AppColors.textTertiary)
        }
      }
      .alignItems(HorizontalAlign.Start)

      Blank()

      Row({ space: AppSizes.tinyGap }) {
        Button(AppStrings.gridView)
          .height(AppSizes.chipHeight)
          .fontSize(AppSizes.fontCaption)
          .fontColor(this.isGridView ? AppColors.textOnPrimary : AppColors.textSecondary)
          .backgroundColor(this.isGridView ? AppColors.primary : AppColors.transparent)
          .borderRadius(AppSizes.pillRadius)
          .padding({ left: AppSizes.chipPadding, right: AppSizes.chipPadding })
          .onClick(() => {
            this.isGridView = true;
          })

        Button(AppStrings.listView)
          .height(AppSizes.chipHeight)
          .fontSize(AppSizes.fontCaption)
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
    .padding({
      left: AppSizes.pagePadding,
      right: AppSizes.pagePadding,
      top: AppSizes.smallGap,
      bottom: AppSizes.smallGap
    })
    .alignItems(VerticalAlign.Center)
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
          .backgroundColor(AppColors.primaryLight)
          .borderRadius(AppSizes.pillRadius)
          .padding({ left: AppSizes.smallGap, right: AppSizes.smallGap })
          .enabled(!this.isQuoteLoading)
          .onClick(() => {
            this.loadQuote();
          })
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
            .border({
              width: AppSizes.borderWidth,
              color: this.selectedCategory === category ?
                AppColors.primary : AppColors.cardBorder
            })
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

  /**
   * 当前筛选条件提示栏：
   * 搜索词或分类生效时显示，并提供一键清除入口，避免用户忘记自己筛选了什么。
   */
  @Builder
  buildActiveFilterBar() {
    Row({ space: AppSizes.smallGap }) {
      Text(AppStrings.activeFilterPrefix)
        .fontSize(AppSizes.fontCaption)
        .fontColor(AppColors.textTertiary)

      if (this.selectedCategory !== AppStrings.allCategories) {
        Text(this.selectedCategory)
          .fontSize(AppSizes.fontCaption)
          .fontWeight(FontWeight.Medium)
          .fontColor(AppColors.primary)
          .backgroundColor(AppColors.primaryLight)
          .padding({ left: AppSizes.smallGap, right: AppSizes.smallGap })
          .borderRadius(AppSizes.pillRadius)
          .maxLines(AppConfig.singleLineMaxLines)
      }

      if (this.keyword.trim().length > 0) {
        Text(AppStrings.keywordFilterPrefix + this.keyword.trim())
          .layoutWeight(1)
          .fontSize(AppSizes.fontCaption)
          .fontColor(AppColors.textSecondary)
          .backgroundColor(AppColors.inputBackground)
          .padding({ left: AppSizes.smallGap, right: AppSizes.smallGap })
          .borderRadius(AppSizes.pillRadius)
          .maxLines(AppConfig.singleLineMaxLines)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      } else {
        Blank()
      }

      Button(AppStrings.clearFilters)
        .height(AppSizes.compactButtonHeight)
        .fontSize(AppSizes.fontCaption)
        .fontWeight(FontWeight.Medium)
        .fontColor(AppColors.primary)
        .backgroundColor(AppColors.primaryLight)
        .borderRadius(AppSizes.pillRadius)
        .padding({ left: AppSizes.smallGap, right: AppSizes.smallGap })
        .onClick(() => {
          this.clearFilters();
        })
    }
    .width(AppSizes.fullWidth)
    .padding({
      left: AppSizes.pagePadding,
      right: AppSizes.pagePadding,
      top: AppSizes.tinyGap,
      bottom: AppSizes.tinyGap
    })
    .alignItems(VerticalAlign.Center)
  }

  /** 卡片上的小标签 */
  @Builder
  buildTinyTag(text: string, textColor: string, backgroundColor: string) {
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
   * 【讲解点】Grid 两列布局：
   * columnsTemplate 来自 AppConfig；GridItem 绑定整卡点击，
   * ForEach 用 product.id 作为 key，避免列表更新时重用错位。
   */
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

        Row({ space: AppSizes.tinyGap }) {
          this.buildTinyTag(product.category, AppColors.primary, AppColors.primaryLight)
          if (product.condition.length > 0) {
            this.buildTinyTag(product.condition, AppColors.textSecondary, AppColors.inputBackground)
          }
        }
        .width(AppSizes.fullWidth)

        Row() {
          Text(formatPrice(product.price))
            .fontSize(AppSizes.fontPrice)
            .fontWeight(FontWeight.Bold)
            .fontColor(product.isSold ? AppColors.textTertiary : AppColors.price)

          Blank()

          if (product.isFreeShipping) {
            this.buildTinyTag(AppStrings.freeShippingTag, AppColors.success, AppColors.successLight)
          }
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
  }

  /**
   * 【讲解点】List 组件（录屏重点）：
   * List 提供纵向滚动容器，ListItem 承载单条商品，
   * ForEach 用 product.id 作为 key；ListItem.onClick 统一跳详情。
   */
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

      Column({ space: AppSizes.smallGap }) {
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

        Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Start }) {
          this.buildTinyTag(product.category, AppColors.primary, AppColors.primaryLight)
          if (product.condition.length > 0) {
            this.buildTinyTag(product.condition, AppColors.textSecondary, AppColors.inputBackground)
          }
          if (product.isFreeShipping) {
            this.buildTinyTag(AppStrings.freeShippingTag, AppColors.success, AppColors.successLight)
          }
        }
        .width(AppSizes.fullWidth)

        Row() {
          Text(formatPrice(product.price))
            .fontSize(AppSizes.fontPrice)
            .fontWeight(FontWeight.Bold)
            .fontColor(product.isSold ? AppColors.textTertiary : AppColors.price)

          Blank()

          if (product.isSold) {
            Text(AppStrings.sold)
              .fontSize(AppSizes.fontCaption)
              .fontColor(AppColors.soldTagText)
          }
        }
        .width(AppSizes.fullWidth)
        .alignItems(VerticalAlign.Center)
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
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
    .alignItems(VerticalAlign.Top)
  }

  /** 已售出角标，网格和列表共用 */
  @Builder
  buildSoldBadge() {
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

  /**
   * 【讲解点】底部两个按钮不是装饰：
   * “我的发布”通过 Router 打开 MyPublish，“发布”通过 Router 打开 Publish，
   * 点击后都由 openPage 统一处理路由异常。
   */
  @Builder
  buildBottomBar() {
    Column() {
      Row({ space: AppSizes.itemGap }) {
        Button(AppStrings.myProductsTitle)
          .layoutWeight(1)
          .height(AppSizes.buttonHeight)
          .fontSize(AppSizes.fontBody)
          .fontWeight(FontWeight.Medium)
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
          .fontWeight(FontWeight.Medium)
          .fontColor(AppColors.textOnPrimary)
          .backgroundColor(AppColors.primary)
          .borderRadius(AppSizes.pillRadius)
          .shadow({
            radius: AppSizes.cardShadowRadius,
            color: AppColors.shadowStrong,
            offsetX: 0,
            offsetY: AppSizes.cardShadowOffsetY
          })
          .onClick(() => {
            this.openPage(AppRoutes.publish);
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

  /**
   * 【讲解点】空态不是死页面：
   * 有筛选条件时提供“清除筛选”和“去发布”，无筛选时提供“去发布”，
   * 两个按钮分别调用 clearFilters 和 openPublish。
   */
  @Builder
  buildEmptyState() {
    Column({ space: AppSizes.itemGap }) {
      Image(getProductImage(AppImages.defaultImage))
        .width(AppSizes.emptyImageSize)
        .height(AppSizes.emptyImageSize)
        .objectFit(ImageFit.Contain)
        .opacity(AppSizes.opacityMuted)

      Text(this.getEmptyText())
        .fontSize(AppSizes.fontBody)
        .fontColor(AppColors.textSecondary)
        .textAlign(TextAlign.Center)

      Row({ space: AppSizes.itemGap }) {
        if (this.hasActiveFilters()) {
          Button(AppStrings.clearFilters)
            .layoutWeight(1)
            .height(AppSizes.buttonHeight)
            .fontSize(AppSizes.fontBody)
            .fontWeight(FontWeight.Medium)
            .fontColor(AppColors.textOnPrimary)
            .backgroundColor(AppColors.primary)
            .borderRadius(AppSizes.pillRadius)
            .onClick(() => {
              this.clearFilters();
            })

          Button(AppStrings.goPublish)
            .layoutWeight(1)
            .height(AppSizes.buttonHeight)
            .fontSize(AppSizes.fontBody)
            .fontWeight(FontWeight.Medium)
            .fontColor(AppColors.primary)
            .backgroundColor(AppColors.primaryLight)
            .borderRadius(AppSizes.pillRadius)
            .onClick(() => {
              this.openPublish();
            })
        } else {
          Button(AppStrings.goPublish)
            .layoutWeight(1)
            .height(AppSizes.buttonHeight)
            .fontSize(AppSizes.fontBody)
            .fontWeight(FontWeight.Medium)
            .fontColor(AppColors.textOnPrimary)
            .backgroundColor(AppColors.primary)
            .borderRadius(AppSizes.pillRadius)
            .onClick(() => {
              this.openPublish();
            })
        }
      }
      .width(AppSizes.fullWidth)
    }
    .width(AppSizes.fullWidth)
    .layoutWeight(1)
    .padding(AppSizes.pagePadding)
    .justifyContent(FlexAlign.Center)
  }
}
