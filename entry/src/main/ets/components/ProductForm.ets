import { AppColors, AppConfig, AppImages, AppSizes, AppStrings } from '../common/Constants';
import { getProductImage } from '../common/ProductUtils';

/**
 * 发布页和编辑页共用的商品表单。
 * 表单只负责收集数据，真正的插入/更新逻辑由父页面通过 onSubmit 回调处理。
 */
@Component
export struct ProductForm {
  @Link title: string;
  @Link priceText: string;
  @Link description: string;
  @Link selectedCategory: string;
  @Link selectedCondition: string;
  @Link isFreeShipping: boolean;
  @Link selectedImage: string;

  @Prop submitLabel: string = '';
  @Prop loadingLabel: string = '';
  @Prop isSubmitting: boolean = false;

  /** 父页面传入的提交回调 */
  onSubmit: () => void = () => {
  };

  build() {
    Column({ space: AppSizes.sectionGap }) {
      // 标题
      Column({ space: AppSizes.smallGap }) {
        this.buildFieldLabel(AppStrings.titleLabel)
        TextInput({ placeholder: AppStrings.titlePlaceholder, text: this.title })
          .width(AppSizes.fullWidth)
          .height(AppSizes.inputHeight)
          .maxLength(AppConfig.maxTitleLength)
          .fontSize(AppSizes.fontBody)
          .fontColor(AppColors.textPrimary)
          .placeholderColor(AppColors.textTertiary)
          .backgroundColor(AppColors.inputBackground)
          .borderRadius(AppSizes.smallRadius)
          .padding({ left: AppSizes.smallGap, right: AppSizes.smallGap })
          .onChange((value: string) => {
            this.title = value;
          })
      }
      .width(AppSizes.fullWidth)
      .alignItems(HorizontalAlign.Start)

      // 价格
      Column({ space: AppSizes.smallGap }) {
        this.buildFieldLabel(AppStrings.priceLabel)
        TextInput({ placeholder: AppStrings.pricePlaceholder, text: this.priceText })
          .width(AppSizes.fullWidth)
          .height(AppSizes.inputHeight)
          .type(InputType.NUMBER_DECIMAL)
          .fontSize(AppSizes.fontBody)
          .fontColor(AppColors.textPrimary)
          .placeholderColor(AppColors.textTertiary)
          .backgroundColor(AppColors.inputBackground)
          .borderRadius(AppSizes.smallRadius)
          .padding({ left: AppSizes.smallGap, right: AppSizes.smallGap })
          .onChange((value: string) => {
            this.priceText = value;
          })
      }
      .width(AppSizes.fullWidth)
      .alignItems(HorizontalAlign.Start)

      // 描述
      Column({ space: AppSizes.smallGap }) {
        this.buildFieldLabel(AppStrings.descriptionLabel)
        TextArea({ placeholder: AppStrings.descriptionPlaceholder, text: this.description })
          .width(AppSizes.fullWidth)
          .height(AppSizes.textAreaHeight)
          .maxLength(AppConfig.maxDescriptionLength)
          .fontSize(AppSizes.fontBody)
          .fontColor(AppColors.textPrimary)
          .placeholderColor(AppColors.textTertiary)
          .backgroundColor(AppColors.inputBackground)
          .borderRadius(AppSizes.smallRadius)
          .padding(AppSizes.smallGap)
          .onChange((value: string) => {
            this.description = value;
          })
      }
      .width(AppSizes.fullWidth)
      .alignItems(HorizontalAlign.Start)

      // 分类：一组胶囊按钮，选中一个分类
      Column({ space: AppSizes.smallGap }) {
        this.buildFieldLabel(AppStrings.categoryLabel)
        Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Start }) {
          ForEach(AppStrings.categories, (category: string) => {
            Button(category)
              .height(AppSizes.chipHeight)
              .fontSize(AppSizes.fontBody)
              .fontColor(this.selectedCategory === category ?
                AppColors.textOnPrimary : AppColors.textSecondary)
              .backgroundColor(this.selectedCategory === category ?
                AppColors.primary : AppColors.inputBackground)
              .borderRadius(AppSizes.pillRadius)
              .padding({ left: AppSizes.chipPadding, right: AppSizes.chipPadding })
              .margin({ right: AppSizes.smallGap, bottom: AppSizes.smallGap })
              .onClick(() => {
                this.selectedCategory = category;
              })
          }, (category: string) => category)
        }
        .width(AppSizes.fullWidth)
      }
      .width(AppSizes.fullWidth)
      .alignItems(HorizontalAlign.Start)

      // 成色：Radio 单选框
      Column({ space: AppSizes.smallGap }) {
        this.buildFieldLabel(AppStrings.conditionLabel)
        Row({ space: AppSizes.sectionGap }) {
          ForEach(AppStrings.conditions, (condition: string) => {
            Row({ space: AppSizes.tinyGap }) {
              Radio({ value: condition, group: AppConfig.conditionRadioGroup })
                .checked(this.selectedCondition === condition)
                .onChange((isChecked: boolean) => {
                  if (isChecked) {
                    this.selectedCondition = condition;
                  }
                })

              Text(condition)
                .fontSize(AppSizes.fontBody)
                .fontColor(AppColors.textPrimary)
            }
          }, (condition: string) => condition)
        }
        .width(AppSizes.fullWidth)
        .alignItems(VerticalAlign.Center)
      }
      .width(AppSizes.fullWidth)
      .alignItems(HorizontalAlign.Start)

      // 包邮：Checkbox 多选框
      Row({ space: AppSizes.smallGap }) {
        Checkbox({
          name: AppConfig.freeShippingCheckboxName,
          group: AppConfig.freeShippingCheckboxGroup
        })
          .select(this.isFreeShipping)
          .selectedColor(AppColors.primary)
          .onChange((isChecked: boolean) => {
            this.isFreeShipping = isChecked;
          })

        Text(AppStrings.freeShippingLabel)
          .fontSize(AppSizes.fontBody)
          .fontColor(AppColors.textPrimary)
      }
      .width(AppSizes.fullWidth)
      .alignItems(VerticalAlign.Center)

      // 预设图片选择
      Column({ space: AppSizes.smallGap }) {
        this.buildFieldLabel(AppStrings.imageLabel)
        List({ space: AppSizes.smallGap }) {
          ForEach(AppImages.presets, (imageKey: string) => {
            ListItem() {
              Image(getProductImage(imageKey))
                .width(AppSizes.presetImageSize)
                .height(AppSizes.presetImageSize)
                .objectFit(ImageFit.Cover)
                .borderRadius(AppSizes.smallRadius)
                .border({
                  width: this.selectedImage === imageKey ?
                    AppSizes.selectedBorderWidth : AppSizes.borderWidth,
                  color: this.selectedImage === imageKey ?
                    AppColors.primary : AppColors.border
                })
                .onClick(() => {
                  this.selectedImage = imageKey;
                })
            }
          }, (imageKey: string) => imageKey)
        }
        .width(AppSizes.fullWidth)
        .height(AppSizes.presetImageSize)
        .listDirection(Axis.Horizontal)
        .scrollBar(BarState.Off)

        Text(AppStrings.imageHint)
          .fontSize(AppSizes.fontCaption)
          .fontColor(AppColors.textTertiary)
      }
      .width(AppSizes.fullWidth)
      .alignItems(HorizontalAlign.Start)

      // 提交按钮
      Button(this.isSubmitting ? this.loadingLabel : this.submitLabel)
        .width(AppSizes.fullWidth)
        .height(AppSizes.buttonHeight)
        .fontSize(AppSizes.fontSubtitle)
        .fontWeight(FontWeight.Medium)
        .fontColor(AppColors.textOnPrimary)
        .backgroundColor(AppColors.primary)
        .borderRadius(AppSizes.pillRadius)
        .opacity(this.isSubmitting ? AppSizes.opacityDisabled : AppSizes.opacityFull)
        .enabled(!this.isSubmitting)
        .onClick(() => {
          console.info('[CampusMarket] ProductForm submit button clicked');
          this.onSubmit();
        })
    }
    .width(AppSizes.fullWidth)
    .padding({
      left: AppSizes.pagePadding,
      right: AppSizes.pagePadding,
      top: AppSizes.sectionGap,
      bottom: AppSizes.pagePadding
    })
    .alignItems(HorizontalAlign.Start)
  }

  /** 表单标签统一字体样式 */
  @Builder
  buildFieldLabel(label: string) {
    Text(label)
      .fontSize(AppSizes.fontBody)
      .fontWeight(FontWeight.Medium)
      .fontColor(AppColors.textPrimary)
  }
}
