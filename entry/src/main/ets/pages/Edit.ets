import { common } from '@kit.AbilityKit';
import { promptAction, router } from '@kit.ArkUI';
import { AppColors, AppConfig, AppImages, AppSizes, AppStrings } from '../common/Constants';
import { PageHeader } from '../components/PageHeader';
import { ProductForm } from '../components/ProductForm';
import { RdbUtils } from '../database/RdbUtils';
import { Product, ProductIdParams } from '../model/Product';

/**
 * 编辑商品页。
 * 根据路由参数中的 productId 加载原数据，保存时执行 UPDATE。
 *
 * 【录屏讲解点】
 * - loadProduct：router.getParams 取 productId，查库后回填表单；
 * - handleSave：保留 createdAt/isSold/sellerName，只更新可编辑字段；
 * - router.back()：保存成功后返回“我的发布”。
 */
@Entry
@Component
struct Edit {
  @State productId: number = 0;
  @State title: string = '';
  @State priceText: string = '';
  @State description: string = '';
  @State selectedCategory: string = AppStrings.otherCategory;
  @State selectedCondition: string = AppStrings.conditions[0];
  @State isFreeShipping: boolean = false;
  @State selectedImage: string = AppImages.presets[0];
  @State isSubmitting: boolean = false;
  @State isLoading: boolean = true;
  @State isFound: boolean = false;
  @State errorMessage: string = '';

  /** 编辑时只更新内容，以下字段保持不变 */
  @State createdAt: number = 0;
  @State isSold: boolean = false;
  @State sellerName: string = AppConfig.defaultSellerName;

  private rdbUtils: RdbUtils = RdbUtils.getInstance();

  aboutToAppear(): void {
    this.loadProduct();
  }

  /**
   * 【讲解点】接收路由参数并回填：
   * router.getParams() 得到 MyPublish 传入的 ProductIdParams；
   * getProductById 查库后，把每个字段写到对应 @State，
   * ProductForm 通过 @Link 自动显示原值。
   */
  private async loadProduct(): Promise<void> {
    this.isLoading = true;
    this.errorMessage = '';
    try {
      const params: ProductIdParams | undefined =
        router.getParams() as ProductIdParams | undefined;
      if (params === undefined || params.productId <= 0) {
        this.isFound = false;
        this.errorMessage = AppStrings.productNotFound;
        return;
      }

      const context: common.Context = getContext(this) as common.Context;
      await this.rdbUtils.init(context);

      const product: Product | null = await this.rdbUtils.getProductById(params.productId);
      if (product === null) {
        this.isFound = false;
        this.errorMessage = AppStrings.productNotFound;
        return;
      }

      this.productId = product.id;
      this.title = product.title;
      this.priceText = product.price.toString();
      this.description = product.description;
      this.selectedCategory = product.category.length > 0 ?
        product.category : AppStrings.otherCategory;
      this.selectedCondition = product.condition.length > 0 ?
        product.condition : AppStrings.conditions[0];
      this.isFreeShipping = product.isFreeShipping;
      this.selectedImage = product.image.length > 0 ?
        product.image : AppImages.presets[0];
      this.createdAt = product.createdAt;
      this.isSold = product.isSold;
      this.sellerName = product.sellerName.length > 0 ?
        product.sellerName : AppConfig.defaultSellerName;
      this.isFound = true;
    } catch (error) {
      this.isFound = false;
      this.errorMessage = AppStrings.loadFailed;
      console.error(`加载待编辑商品失败: ${JSON.stringify(error)}`);
    } finally {
      this.isLoading = false;
    }
  }

  /**
   * 【讲解点】保存修改：
   * 校验规则与发布页一致；
   * 组装 Product 时必须带上 id，updateProduct 才能定位记录；
   * createdAt、isSold、sellerName 使用加载时保存的原值，避免编辑覆盖状态。
   */
  private async handleSave(): Promise<void> {
    console.info('[CampusMarket] Edit handleSave start');
    if (this.isSubmitting) {
      return;
    }

    const title: string = this.title.trim();
    const priceInput: string = this.priceText.trim();
    if (title.length === 0 || priceInput.length === 0) {
      promptAction.showToast({ message: AppStrings.requiredHint });
      return;
    }

    const price: number = Number(priceInput);
    if (Number.isNaN(price) || price <= 0 || price > AppConfig.maxPrice) {
      promptAction.showToast({ message: AppStrings.invalidPrice });
      return;
    }

    this.isSubmitting = true;
    try {
      const context: common.Context = getContext(this) as common.Context;
      await this.rdbUtils.init(context);
      console.info(`[CampusMarket] Edit saving id=${this.productId}, title=${title}`);

      // 带 id 的 Product：updateProduct 内部用 id 作为 WHERE 条件
      const product: Product = {
        id: this.productId,
        title: title,
        price: price,
        description: this.description.trim(),
        image: this.selectedImage,
        isSold: this.isSold,
        category: this.selectedCategory,
        condition: this.selectedCondition,
        isFreeShipping: this.isFreeShipping,
        sellerName: this.sellerName,
        createdAt: this.createdAt
      };
      const rows: number = await this.rdbUtils.updateProduct(product);
      console.info(`[CampusMarket] Edit updated rows=${rows}`);
      if (rows <= 0) {
        promptAction.showToast({ message: AppStrings.operationFailed });
        return;
      }

      // 返回“我的发布”，页面 onPageShow 会重新查询并显示修改后的内容
      promptAction.showToast({ message: AppStrings.saveSuccess });
      console.info('[CampusMarket] Edit calling router.back');
      router.back();
    } catch (error) {
      console.error(`[CampusMarket] 保存商品失败: ${JSON.stringify(error)}`);
      promptAction.showToast({ message: AppStrings.operationFailed });
    } finally {
      this.isSubmitting = false;
    }
  }

  build() {
    Column() {
      PageHeader({
        title: AppStrings.editTitle,
        onBack: () => {
          router.back();
        }
      })

      if (this.isLoading) {
        this.buildLoadingState()
      } else if (!this.isFound) {
        this.buildErrorState()
      } else {
        Scroll() {
          ProductForm({
            title: $title,
            priceText: $priceText,
            description: $description,
            selectedCategory: $selectedCategory,
            selectedCondition: $selectedCondition,
            isFreeShipping: $isFreeShipping,
            selectedImage: $selectedImage,
            submitLabel: AppStrings.save,
            loadingLabel: AppStrings.saving,
            isSubmitting: this.isSubmitting,
            onSubmit: () => {
              this.handleSave();
            }
          })
        }
        .width(AppSizes.fullWidth)
        .layoutWeight(1)
        .scrollBar(BarState.Off)
      }
    }
    .width(AppSizes.fullWidth)
    .height(AppSizes.fullHeight)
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

  /** 商品不存在或加载失败 */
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
