/**
 * 全局常量统一入口。
 * 页面中禁止直接写颜色值、尺寸数字和中文文案，统一从这里引用。
 *
 * 【讲解点】按用途分为五组：
 * - AppColors：颜色；AppSizes：尺寸；AppStrings：中文文案；
 * - AppConfig：业务参数（卖家名、长度上限、刷新延迟等）；
 * - AppImages / AppRoutes：图片 key 与页面路由。
 * 改主题或改文案时只动这一个文件，所有页面自动生效。
 */
export class AppColors {
  /** 品牌主色：闲鱼风格橙色 */
  static readonly primary: string = '#FF6B35';
  /** 深主色，用于渐变按钮和强调操作 */
  static readonly primaryDeep: string = '#E8531F';
  /** 首页 Hero 渐变起始色 */
  static readonly primaryGradientStart: string = '#FF8A4C';
  /** 首页 Hero 渐变结束色 */
  static readonly primaryGradientEnd: string = '#FF4F2E';
  /** 主色浅背景，用于选中态、标签底色 */
  static readonly primaryLight: string = '#FFF1EA';
  /** 页面背景色 */
  static readonly background: string = '#F5F6F8';
  /** 卡片、弹窗等表面色 */
  static readonly surface: string = '#FFFFFF';
  /** 输入框背景色 */
  static readonly inputBackground: string = '#F7F8FA';
  /** 主要文字 */
  static readonly textPrimary: string = '#1F2329';
  /** 次要文字 */
  static readonly textSecondary: string = '#646A73';
  /** 辅助/占位文字 */
  static readonly textTertiary: string = '#8F959E';
  /** 主色背景上的文字 */
  static readonly textOnPrimary: string = '#FFFFFF';
  /** 边框色 */
  static readonly border: string = '#E5E6EB';
  /** 分割线 */
  static readonly divider: string = '#F0F1F3';
  /** 价格文字 */
  static readonly price: string = '#FF4D2D';
  /** 危险操作 */
  static readonly danger: string = '#F53F3F';
  /** 成功状态 */
  static readonly success: string = '#00B42A';
  /** 成功状态浅背景 */
  static readonly successLight: string = '#E8F8EE';
  /** 警告状态 */
  static readonly warning: string = '#FF7D00';
  /** 警告状态浅背景 */
  static readonly warningLight: string = '#FFF4E8';
  /** 危险状态浅背景 */
  static readonly dangerLight: string = '#FFF0F0';
  /** “已售出”标签背景 */
  static readonly soldTagBackground: string = '#E8E8E8';
  /** “已售出”标签文字 */
  static readonly soldTagText: string = '#86909C';
  /** 弹窗遮罩 */
  static readonly mask: string = '#66000000';
  /** 卡片阴影 */
  static readonly shadow: string = '#14000000';
  /** 弱阴影，用于普通卡片 */
  static readonly shadowSoft: string = '#0F000000';
  /** 强阴影，用于 Hero 和悬浮底栏 */
  static readonly shadowStrong: string = '#1F000000';
  /** 卡片描边 */
  static readonly cardBorder: string = '#F0F1F3';
  /** 禁用态 */
  static readonly disabled: string = '#C9CDD4';
  /** 纯白与透明，便于统一引用 */
  static readonly white: string = '#FFFFFF';
  static readonly transparent: string = '#00000000';
}

/**
 * 全局尺寸，ArkUI 中数字默认单位为 vp（字体为 fp）。
 */
export class AppSizes {
  /** 页面左右内边距 */
  static readonly pagePadding: number = 16;
  /** 大区块之间的间距 */
  static readonly sectionGap: number = 20;
  /** 列表/网格项之间的间距 */
  static readonly itemGap: number = 12;
  /** 小间距 */
  static readonly smallGap: number = 8;
  /** 极小间距 */
  static readonly tinyGap: number = 4;

  /** 卡片圆角 */
  static readonly cardRadius: number = 16;
  /** 小圆角，用于图片、输入框 */
  static readonly smallRadius: number = 8;
  /** 胶囊按钮圆角 */
  static readonly pillRadius: number = 24;
  /** 首页 Hero 底部圆角 */
  static readonly heroRadius: number = 28;
  /** 悬浮底栏圆角 */
  static readonly floatingBarRadius: number = 22;
  /** 悬浮底栏内边距 */
  static readonly floatingBarPadding: number = 6;
  /** 导航返回按钮高度 */
  static readonly headerButtonHeight: number = 34;
  /** 卡片阴影半径 */
  static readonly cardShadowRadius: number = 12;
  /** 卡片阴影 Y 偏移 */
  static readonly cardShadowOffsetY: number = 4;
  /** 表单分区卡片内边距 */
  static readonly sectionCardPadding: number = 14;
  /** 表单标签前的橙色圆点尺寸 */
  static readonly accentDotSize: number = 6;

  /** 自定义导航栏高度 */
  static readonly navBarHeight: number = 56;
  /** 底部 Tab 高度 */
  static readonly tabBarHeight: number = 56;
  /** 主按钮高度 */
  static readonly buttonHeight: number = 48;
  /** 输入框高度 */
  static readonly inputHeight: number = 48;
  /** 多行描述输入框高度 */
  static readonly textAreaHeight: number = 120;
  /** 搜索框高度 */
  static readonly searchBarHeight: number = 44;
  /** 分类胶囊高度 */
  static readonly chipHeight: number = 32;
  /** 分类胶囊左右内边距 */
  static readonly chipPadding: number = 14;
  /** 商品管理卡片的操作按钮高度 */
  static readonly actionButtonHeight: number = 36;
  /** 搜索按钮宽度 */
  static readonly searchButtonWidth: number = 72;
  /** 搜索框内清空按钮尺寸 */
  static readonly searchClearButtonSize: number = 32;
  /** 图片选中角标尺寸 */
  static readonly presetCheckSize: number = 22;
  /** 空态插图尺寸 */
  static readonly emptyImageSize: number = 88;
  /** 紧凑型筛选按钮高度 */
  static readonly compactButtonHeight: number = 30;
  /** 重试按钮宽度 */
  static readonly retryButtonWidth: number = 120;

  /** 列表项中的商品缩略图 */
  static readonly listImageSize: number = 96;
  /** 网格卡片中的商品图高度 */
  static readonly gridImageHeight: number = 140;
  /** 网格卡片标题固定高度，保证同排卡片对齐 */
  static readonly gridTitleHeight: number = 40;
  /** 详情页大图高度 */
  static readonly detailImageHeight: number = 280;
  /** 发布页预设图片的选择尺寸 */
  static readonly presetImageSize: number = 80;
  /** 选中图片时的高亮边框宽度 */
  static readonly selectedBorderWidth: number = 2;
  /** 图标尺寸 */
  static readonly iconSize: number = 20;
  /** 加载指示器尺寸 */
  static readonly loadingIndicatorSize: number = 32;
  /** 头像尺寸 */
  static readonly avatarSize: number = 40;

  /** 字号 */
  static readonly fontCaption: number = 12;
  static readonly fontBody: number = 14;
  static readonly fontSubtitle: number = 16;
  static readonly fontSection: number = 17;
  static readonly fontTitle: number = 18;
  static readonly fontHeadline: number = 22;
  static readonly fontHero: number = 26;
  static readonly fontHeroSubtitle: number = 13;
  static readonly fontSummaryNumber: number = 24;
  static readonly fontPrice: number = 18;
  static readonly fontPriceLarge: number = 26;
  /** 正文字体行高 */
  static readonly lineHeightBody: number = 22;

  /** 1vp 边框 */
  static readonly borderWidth: number = 1;
  /** 完全显示时的透明度 */
  static readonly opacityFull: number = 1;
  /** 次要文字/装饰透明度 */
  static readonly opacityMuted: number = 0.82;
  /** 禁用态透明度 */
  static readonly opacityDisabled: number = 0.5;

  /** 通用百分比宽度/高度，避免页面里到处写 '100%' */
  static readonly fullWidth: string = '100%';
  static readonly fullHeight: string = '100%';
}

/**
 * 业务配置项与内部标识。
 */
export class AppConfig {
  /** 首页网格两列布局模板 */
  static readonly gridColumnsTemplate: string = '1fr 1fr';
  /** 价格保留几位小数 */
  static readonly priceFractionDigits: number = 2;
  /** 当前登录用户（简化版作业中用固定值代替登录系统） */
  static readonly defaultSellerName: string = '我';

  /** 商品标题最大长度 */
  static readonly maxTitleLength: number = 30;
  /** 商品描述最大长度 */
  static readonly maxDescriptionLength: number = 500;
  /** 价格上限，避免误输入过大数字 */
  static readonly maxPrice: number = 999999;
  /** 商品标题最多显示两行 */
  static readonly productTitleMaxLines: number = 2;
  /** 商品描述在列表中最多显示一行 */
  static readonly descriptionMaxLines: number = 1;
  /** 首页名言最多显示三行 */
  static readonly quoteMaxLines: number = 3;
  /** 单行标签、标题的最大行数 */
  static readonly singleLineMaxLines: number = 1;

  /** Radio 的单选组名 */
  static readonly conditionRadioGroup: string = 'productCondition';
  /** 包邮 Checkbox 的内部名称与组名 */
  static readonly freeShippingCheckboxName: string = 'freeShipping';
  static readonly freeShippingCheckboxGroup: string = 'publishOptions';

  /** 免费第三方名言接口，不需要 API Key */
  static readonly quoteApiUrl: string = 'https://v1.hitokoto.cn/?encode=json';
  /** 网络请求超时时间，单位毫秒 */
  static readonly networkTimeout: number = 5000;
  /** 页面重新显示后等待 RDB 读连接同步的延迟，单位毫秒 */
  static readonly rdbRefreshDelay: number = 300;

  /** “我的发布”状态筛选值：全部 / 在售 / 已售 */
  static readonly statusFilterAll: string = 'all';
  static readonly statusFilterOnSale: string = 'onSale';
  static readonly statusFilterSold: string = 'sold';

  /** 首页排序值：最新发布 / 价格升序 / 价格降序 */
  static readonly sortLatest: string = 'latest';
  static readonly sortPriceAsc: string = 'priceAsc';
  static readonly sortPriceDesc: string = 'priceDesc';
}

/**
 * 全局文案，避免在组件里散落硬编码字符串。
 */
export class AppStrings {
  static readonly appName: string = '校园二手集市';
  static readonly homeTitle: string = '校园集市';
  static readonly homeSubtitle: string = '发现身边的校园好物';
  static readonly recommendTitle: string = '为你推荐';
  static readonly productCountPrefix: string = '共 ';
  static readonly productCountSuffix: string = ' 件好物';
  static readonly publishTitle: string = '发布闲置';
  static readonly detailTitle: string = '商品详情';
  static readonly myProductsTitle: string = '我的发布';
  static readonly editTitle: string = '编辑商品';
  static readonly back: string = '返回';

  /** 底部导航 */
  static readonly tabHome: string = '首页';
  static readonly tabPublish: string = '发布';
  static readonly tabMine: string = '我的';

  static readonly search: string = '搜索';
  static readonly searchPlaceholder: string = '搜索你想要的宝贝';
  static readonly clearSymbol: string = '×';
  static readonly emptyProducts: string = '还没有商品，去发布第一件闲置吧';
  static readonly emptyMyProducts: string = '你还没有发布过商品';
  static readonly emptyMyHint: string = '发布后会显示在这里，支持编辑和上下架';
  static readonly goPublish: string = '去发布';
  static readonly clearFilters: string = '清除筛选';
  static readonly activeFilterPrefix: string = '已筛选';
  static readonly keywordFilterPrefix: string = '关键词：';
  static readonly manageHint: string = '点击统计可筛选，支持编辑、上下架或删除';
  static readonly emptySearchResult: string = '没有找到相关商品';
  static readonly emptyFilteredOnSale: string = '暂无在售商品';
  static readonly emptyFilteredSold: string = '暂无已售商品';
  static readonly viewAll: string = '查看全部';
  static readonly loading: string = '加载中...';
  static readonly loadingProduct: string = '加载商品中...';
  static readonly loadFailed: string = '加载失败，请稍后重试';
  static readonly productNotFound: string = '商品不存在或已删除';
  static readonly retry: string = '重新加载';
  static readonly noImage: string = '暂无图片';

  /** 首页视图切换 */
  static readonly gridView: string = '网格';
  static readonly listView: string = '列表';

  /** 首页排序 */
  static readonly sortLabel: string = '排序';
  static readonly sortLatest: string = '最新发布';
  static readonly sortPriceAsc: string = '价格从低到高';
  static readonly sortPriceDesc: string = '价格从高到低';

  /** 首页第三方名言卡片 */
  static readonly quoteTitle: string = '今日寄语';
  static readonly quoteLoading: string = '正在获取今日寄语...';
  static readonly quoteFallback: string = '保持热爱，奔赴山海。';
  static readonly quoteFallbackSource: string = '网络开小差了';
  static readonly quoteFromPrefix: string = '—— ';
  static readonly quoteRefresh: string = '换一句';

  /** 详情页 */
  static readonly contactSeller: string = '联系卖家';
  static readonly soldContactDisabled: string = '该商品已售出';
  static readonly soldCannotContact: string = '该商品已售出，无法联系卖家';
  static readonly contactRequestSent: string = '已发送联系请求';
  static readonly sellerPrefix: string = '卖家：';
  static readonly publishedAtPrefix: string = '发布于 ';
  static readonly detailTip: string = '校园面交 · 请当面验货后再确认交易';

  /** 操作按钮 */
  static readonly publish: string = '发布';
  static readonly publishing: string = '发布中...';
  static readonly save: string = '保存';
  static readonly saving: string = '保存中...';
  static readonly edit: string = '编辑';
  static readonly delete: string = '删除';
  static readonly cancel: string = '取消';
  static readonly confirm: string = '确定';
  static readonly markSold: string = '标记已售';
  static readonly markAvailable: string = '重新上架';

  /** 状态与提示 */
  static readonly sold: string = '已售出';
  static readonly onSale: string = '在售';
  static readonly freeShippingTag: string = '包邮';
  static readonly publishSuccess: string = '发布成功';
  static readonly saveSuccess: string = '保存成功';
  static readonly deleteSuccess: string = '删除成功';
  static readonly statusUpdated: string = '状态已更新';
  static readonly operationFailed: string = '操作失败';
  static readonly confirmDeleteTitle: string = '确认删除';
  static readonly confirmDeleteMessage: string = '删除后无法恢复，确定要删除这件商品吗？';
  static readonly requiredHint: string = '请填写完整信息';
  static readonly invalidPrice: string = '请输入正确的价格';
  static readonly longPressDeleteHint: string = '长按商品可删除';

  /** 表单相关 */
  static readonly requiredMark: string = '*';
  static readonly selectedCheck: string = '✓';
  static readonly titleLabel: string = '商品标题';
  static readonly titlePlaceholder: string = '请输入商品标题';
  static readonly priceLabel: string = '价格';
  static readonly pricePlaceholder: string = '请输入价格';
  static readonly descriptionLabel: string = '商品描述';
  static readonly descriptionPlaceholder: string = '介绍一下商品的成色、入手渠道等';
  static readonly imageLabel: string = '商品图片';
  static readonly imagePlaceholder: string = '请输入图片 URL';
  static readonly imageHint: string = '点击选择一张预设图片';
  static readonly categoryLabel: string = '商品分类';
  static readonly conditionLabel: string = '商品成色';
  static readonly tradeMethodLabel: string = '交易方式';
  static readonly freeShippingLabel: string = '支持包邮';
  static readonly summaryAll: string = '全部闲置';
  static readonly summaryOnSale: string = '在售';
  static readonly summarySold: string = '已售';
  static readonly sellerLabel: string = '卖家';
  static readonly allCategories: string = '全部';
  static readonly otherCategory: string = '其他';

  /** 金额符号 */
  static readonly currencySymbol: string = '¥';
  static readonly noDescription: string = '暂无描述';
  static readonly imageLoadFailed: string = '图片加载失败';

  /** 商品分类，发布页用于分类选择 */
  static readonly categories: string[] = ['教材书籍', '数码电子', '生活用品', '运动户外', '其他'];
  /** 商品成色，发布页用 Radio 单选 */
  static readonly conditions: string[] = ['全新', '九成新', '七成新'];
}

/**
 * 数据库层错误信息，集中管理以便规范检查。
 */
export class DbMessages {
  static readonly notInitialized: string = '数据库尚未初始化，请先调用 RdbUtils.getInstance().init(context)';
  static readonly updateIdInvalid: string = '更新商品时 id 必须大于 0';
}

/**
 * 预设商品图片的 key。
 * 数据库中保存 key，渲染时由 ProductUtils 转成 $r 资源或网络 URL。
 */
export class AppImages {
  static readonly book: string = 'book';
  static readonly digital: string = 'digital';
  static readonly daily: string = 'daily';
  static readonly sports: string = 'sports';
  static readonly defaultImage: string = 'default';

  /** 发布页可以选择的预设图片 */
  static readonly presets: string[] = [
    AppImages.book,
    AppImages.digital,
    AppImages.daily,
    AppImages.sports
  ];
}

/**
 * 页面路由与组件导航名称。
 * - productDetail 是 Navigation 的 NavPathStack 名称；
 * - 其余路径对应 main_pages.json 中登记的 @Entry 页面。
 */
export class AppRoutes {
  static readonly index: string = 'pages/Index';
  static readonly productDetail: string = 'productDetail';
  static readonly publish: string = 'pages/Publish';
  static readonly edit: string = 'pages/Edit';
  static readonly myPublish: string = 'pages/MyPublish';
}
