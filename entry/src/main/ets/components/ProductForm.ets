import { AppColors, AppConfig, AppImages, AppSizes, AppStrings } from '../common/Constants';
import { getProductImage } from '../common/ProductUtils';

/**
 * 发布页和编辑页共用的商品表单。
 * 表单只负责收集数据，真正的插入/更新逻辑由父页面通过 onSubmit 回调处理。
 *
 * 【录屏讲解点】
 * - 标题/价格 TextInput、描述 TextArea；
 * - Radio 成色单选、Checkbox 包邮；
 * - Image 本地预设图片选择；
 * - onSubmit 把提交动作交给 Publish/Edit 页面。
 */
@Component
export struct ProductForm {
  // 【讲解点】@Link 与父页面 @State 双向同步：
  // 用户在表单里输入/选择后，Publish 或 Edit 页面能直接拿到最新值。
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
    Column({ space: AppSizes.itemGap }) {
      // 标题
      Column({ space: AppSizes.smallGap }) {
        Row() {
          this.buildFieldLabel(AppStrings.titleLabel, true)
          Blank()
          Text(`${this.title.length}/${AppConfig.maxTitleLength}`)
            .fontSize(AppSizes.fontCaption)
            .fontColor(this.title.length >= AppConfig.maxTitleLength ?
              AppColors.warning : AppColors.textTertiary)
        }
        .width(AppSizes.fullWidth)
        .alignItems(VerticalAlign.Center)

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
      .padding(AppSizes.sectionCardPadding)
      .backgroundColor(AppColors.surface)
      .borderRadius(AppSizes.cardRadius)
      .shadow({
        radius: AppSizes.cardShadowRadius,
        color: AppColors.shadowSoft,
        offsetX: 0,
        offsetY: AppSizes.cardShadowOffsetY
      })
      .alignItems(HorizontalAlign.Start)

      // 价格
      Column({ space: AppSizes.smallGap }) {
        this.buildFieldLabel(AppStrings.priceLabel, true)
        Row({ space: AppSizes.smallGap }) {
          Text(AppStrings.currencySymbol)
            .fontSize(AppSizes.fontSubtitle)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppColors.price)

          TextInput({ placeholder: AppStrings.pricePlaceholder, text: this.priceText })
            .layoutWeight(1)
            .height(AppSizes.inputHeight)
            .type(InputType.NUMBER_DECIMAL)
            .fontSize(AppSizes.fontBody)
            .fontColor(AppColors.textPrimary)
            .placeholderColor(AppColors.textTertiary)
            .backgroundColor(AppColors.transparent)
            .padding(0)
            .onChange((value: string) => {
              this.priceText = value;
            })
        }
        .width(AppSizes.fullWidth)
        .height(AppSizes.inputHeight)
        .padding({ left: AppSizes.smallGap, right: AppSizes.smallGap })
        .backgroundColor(AppColors.inputBackground)
        .borderRadius(AppSizes.smallRadius)
        .alignItems(VerticalAlign.Center)
      }
      .width(AppSizes.fullWidth)
      .padding(AppSizes.sectionCardPadding)
      .backgroundColor(AppColors.surface)
      .borderRadius(AppSizes.cardRadius)
      .shadow({
        radius: AppSizes.cardShadowRadius,
        color: AppColors.shadowSoft,
        offsetX: 0,
        offsetY: AppSizes.cardShadowOffsetY
      })
      .alignItems(HorizontalAlign.Start)

      // 描述
      Column({ space: AppSizes.smallGap }) {
        Row() {
          this.buildFieldLabel(AppStrings.descriptionLabel, false)
          Blank()
          Text(`${this.description.length}/${AppConfig.maxDescriptionLength}`)
            .fontSize(AppSizes.fontCaption)
            .fontColor(this.description.length >= AppConfig.maxDescriptionLength ?
              AppColors.warning : AppColors.textTertiary)
        }
        .width(AppSizes.fullWidth)
        .alignItems(VerticalAlign.Center)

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
      .padding(AppSizes.sectionCardPadding)
      .backgroundColor(AppColors.surface)
      .borderRadius(AppSizes.cardRadius)
      .shadow({
        radius: AppSizes.cardShadowRadius,
        color: AppColors.shadowSoft,
        offsetX: 0,
        offsetY: AppSizes.cardShadowOffsetY
      })
      .alignItems(HorizontalAlign.Start)

      // 分类：一组胶囊按钮，选中一个分类
      Column({ space: AppSizes.smallGap }) {
        this.buildFieldLabel(AppStrings.categoryLabel, false)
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
      .padding(AppSizes.sectionCardPadding)
      .backgroundColor(AppColors.surface)
      .borderRadius(AppSizes.cardRadius)
      .shadow({
        radius: AppSizes.cardShadowRadius,
        color: AppColors.shadowSoft,
        offsetX: 0,
        offsetY: AppSizes.cardShadowOffsetY
      })
      .alignItems(HorizontalAlign.Start)

      // 【讲解点】成色使用 Radio 单选：
      // 同一 group 下只能选中一个；onChange 只在 isChecked=true 时更新状态。
      Column({ space: AppSizes.smallGap }) {
        this.buildFieldLabel(AppStrings.conditionLabel, false)
        Row({ space: AppSizes.sectionGap }) {
          ForEach(AppStrings.conditions, (condition: string) => {
            Row({ space: AppSizes.tinyGap }) {
              Radio({ value: condition, group: AppConfig.conditionRadioGroup })
                .checked(this.selectedCondition === condition)
                .radioStyle({
                  checkedBackgroundColor: AppColors.primary,
                  uncheckedBorderColor: AppColors.border,
                  indicatorColor: AppColors.textOnPrimary
                })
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
      .padding(AppSizes.sectionCardPadding)
      .backgroundColor(AppColors.surface)
      .borderRadius(AppSizes.cardRadius)
      .shadow({
        radius: AppSizes.cardShadowRadius,
        color: AppColors.shadowSoft,
        offsetX: 0,
        offsetY: AppSizes.cardShadowOffsetY
      })
      .alignItems(HorizontalAlign.Start)

      // 【讲解点】包邮使用 Checkbox：
      // select 控制选中状态，onChange 把布尔值同步给父页面。
      Column({ space: AppSizes.smallGap }) {
        this.buildFieldLabel(AppStrings.tradeMethodLabel, false)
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
      }
      .width(AppSizes.fullWidth)
      .padding(AppSizes.sectionCardPadding)
      .backgroundColor(AppColors.surface)
      .borderRadius(AppSizes.cardRadius)
      .shadow({
        radius: AppSizes.cardShadowRadius,
        color: AppColors.shadowSoft,
        offsetX: 0,
        offsetY: AppSizes.cardShadowOffsetY
      })
      .alignItems(HorizontalAlign.Start)

      // 【讲解点】图片选择：
      // 数据库保存的是 book/digital/daily/sports 等 key；
      // getProductImage 把 key 转成 $r 本地 SVG 资源，避免在数据库中保存 Resource 对象。
      Column({ space: AppSizes.smallGap }) {
        this.buildFieldLabel(AppStrings.imageLabel, false)
        List({ space: AppSizes.smallGap }) {
          ForEach(AppImages.presets, (imageKey: string) => {
            ListItem() {
              Stack({ alignContent: Alignment.TopEnd }) {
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

                if (this.selectedImage === imageKey) {
                  Row() {
                    Text(AppStrings.selectedCheck)
                      .fontSize(AppSizes.fontCaption)
                      .fontWeight(FontWeight.Bold)
                      .fontColor(AppColors.textOnPrimary)
                  }
                  .width(AppSizes.presetCheckSize)
                  .height(AppSizes.presetCheckSize)
                  .justifyContent(FlexAlign.Center)
                  .alignItems(VerticalAlign.Center)
                  .backgroundColor(AppColors.primary)
                  .borderRadius(AppSizes.presetCheckSize / 2)
                  .margin({ top: AppSizes.tinyGap, right: AppSizes.tinyGap })
                }
              }
              .width(AppSizes.presetImageSize)
              .height(AppSizes.presetImageSize)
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
      .padding(AppSizes.sectionCardPadding)
      .backgroundColor(AppColors.surface)
      .borderRadius(AppSizes.cardRadius)
      .shadow({
        radius: AppSizes.cardShadowRadius,
        color: AppColors.shadowSoft,
        offsetX: 0,
        offsetY: AppSizes.cardShadowOffsetY
      })
      .alignItems(HorizontalAlign.Start)

      // 【讲解点】提交按钮：
      // ProductForm 不直接写数据库，只调用父页面传入的 onSubmit；
      // isSubmitting 防止重复点击，按钮文字和透明度提供反馈。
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
        .shadow({
          radius: AppSizes.cardShadowRadius,
          color: AppColors.shadowStrong,
          offsetX: 0,
          offsetY: AppSizes.cardShadowOffsetY
        })
        .onClick(() => {
          console.info('[CampusMarket] ProductForm submit button clicked');
          this.onSubmit();
        })
    }
    .width(AppSizes.fullWidth)
    .padding({
      left: AppSizes.pagePadding,
      right: AppSizes.pagePadding,
      top: AppSizes.pagePadding,
      bottom: AppSizes.pagePadding
    })
    .alignItems(HorizontalAlign.Start)
  }

  /** 表单标签统一字体样式：橙色圆点 + 标题；必填项追加红色星号 */
  @Builder
  buildFieldLabel(label: string, isRequired: boolean) {
    Row({ space: AppSizes.smallGap }) {
      Circle()
        .width(AppSizes.accentDotSize)
        .height(AppSizes.accentDotSize)
        .fill(AppColors.primary)

      Text(label)
        .fontSize(AppSizes.fontBody)
        .fontWeight(FontWeight.Medium)
        .fontColor(AppColors.textPrimary)

      if (isRequired) {
        Text(AppStrings.requiredMark)
          .fontSize(AppSizes.fontBody)
          .fontWeight(FontWeight.Medium)
          .fontColor(AppColors.danger)
      }
    }
    .alignItems(VerticalAlign.Center)
  }
}
