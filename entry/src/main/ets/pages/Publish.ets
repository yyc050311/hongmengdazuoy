import { common } from '@kit.AbilityKit';
import { promptAction, router } from '@kit.ArkUI';
import { AppColors, AppConfig, AppImages, AppSizes, AppStrings } from '../common/Constants';
import { PageHeader } from '../components/PageHeader';
import { ProductForm } from '../components/ProductForm';
import { RdbUtils } from '../database/RdbUtils';
import { Product } from '../model/Product';

/**
 * 发布商品页。
 * 表单数据通过 @Link 与 ProductForm 双向同步，点击发布后插入数据库。
 *
 * 【录屏讲解点】
 * - aboutToAppear / prepareDatabase：提前打开数据库；
 * - handlePublish：标题、价格校验 → 组装 Product → insertProduct；
 * - router.back()：发布成功后返回上一页。
 */
@Entry
@Component
struct Publish {
  @State title: string = '';
  @State priceText: string = '';
  @State description: string = '';
  @State selectedCategory: string = AppStrings.otherCategory;
  @State selectedCondition: string = AppStrings.conditions[0];
  @State isFreeShipping: boolean = false;
  @State selectedImage: string = AppImages.presets[0];
  @State isSubmitting: boolean = false;

  private rdbUtils: RdbUtils = RdbUtils.getInstance();

  aboutToAppear(): void {
    // 用户填写表单期间提前打开数据库，提交时就不用再等待初始化
    this.prepareDatabase();
  }

  /**
   * 【讲解点】提前初始化数据库：
   * 用户填表期间就把 RdbStore 打开，点击发布时无需再等初始化；
   * 这里失败只记录日志，handlePublish 中还会再次 init 并提示用户。
   */
  private async prepareDatabase(): Promise<void> {
    try {
      const context: common.Context = getContext(this) as common.Context;
      await this.rdbUtils.init(context);
    } catch (error) {
      console.error(`数据库预初始化失败: ${JSON.stringify(error)}`);
    }
  }

  /**
   * 【讲解点】发布主流程：
   * 1. isSubmitting 防止重复提交；
   * 2. 标题和价格不能为空，价格必须是 0~maxPrice 的数字；
   * 3. 组装 Product，id=0 交给自增主键，createdAt 用 Date.now()；
   * 4. await insertProduct 真正写入数据库；
   * 5. Toast 提示后 router.back() 返回首页。
   */
  private async handlePublish(): Promise<void> {
    console.info('[CampusMarket] handlePublish start');
    if (this.isSubmitting) {
      console.warn('[CampusMarket] handlePublish ignored: submitting');
      return;
    }

    // 第一步：非空校验
    const title: string = this.title.trim();
    const priceInput: string = this.priceText.trim();
    if (title.length === 0 || priceInput.length === 0) {
      console.warn('[CampusMarket] handlePublish validation failed: empty title or price');
      promptAction.showToast({ message: AppStrings.requiredHint });
      return;
    }

    // 第二步：价格必须是合法数字，且不能为负数或超过上限
    const price: number = Number(priceInput);
    if (Number.isNaN(price) || price <= 0 || price > AppConfig.maxPrice) {
      console.warn(`[CampusMarket] handlePublish validation failed: price=${priceInput}`);
      promptAction.showToast({ message: AppStrings.invalidPrice });
      return;
    }

    this.isSubmitting = true;
    try {
      const context: common.Context = getContext(this) as common.Context;
      await this.rdbUtils.init(context);
      console.info(`[CampusMarket] handlePublish inserting title=${title}, price=${price}`);

      // 第三步：组装 Product。id=0 表示新增，由 SQLite 自增主键生成
      const product: Product = {
        id: 0,
        title: title,
        price: price,
        description: this.description.trim(),
        image: this.selectedImage,
        isSold: false,
        category: this.selectedCategory,
        condition: this.selectedCondition,
        isFreeShipping: this.isFreeShipping,
        sellerName: AppConfig.defaultSellerName,
        createdAt: Date.now()
      };
      // 第四步：await 插入，拿到自增 id
      const rowId: number = await this.rdbUtils.insertProduct(product);
      console.info(`[CampusMarket] handlePublish inserted id=${rowId}`);
      if (rowId <= 0) {
        promptAction.showToast({ message: AppStrings.operationFailed });
        return;
      }

      // 第五步：提示成功后返回上一页，首页 onPageShow 会重新查询
      promptAction.showToast({ message: AppStrings.publishSuccess });
      router.back();
    } catch (error) {
      console.error(`[CampusMarket] 发布商品失败: ${JSON.stringify(error)}`);
      promptAction.showToast({ message: AppStrings.operationFailed });
    } finally {
      this.isSubmitting = false;
    }
  }

  build() {
    Column() {
      PageHeader({
        title: AppStrings.publishTitle,
        onBack: () => {
          router.back();
        }
      })

      Scroll() {
        ProductForm({
          title: $title,
          priceText: $priceText,
          description: $description,
          selectedCategory: $selectedCategory,
          selectedCondition: $selectedCondition,
          isFreeShipping: $isFreeShipping,
          selectedImage: $selectedImage,
          submitLabel: AppStrings.publish,
          loadingLabel: AppStrings.publishing,
          isSubmitting: this.isSubmitting,
          onSubmit: () => {
            this.handlePublish();
          }
        })
      }
      .width(AppSizes.fullWidth)
      .layoutWeight(1)
      .scrollBar(BarState.Off)
    }
    .width(AppSizes.fullWidth)
    .height(AppSizes.fullHeight)
    .backgroundColor(AppColors.background)
  }
}
