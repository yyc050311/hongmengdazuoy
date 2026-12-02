import { AppConfig, AppImages, AppStrings } from './Constants';

/**
 * 把价格格式化成 ¥12.00 的形式。
 * 金额符号和小数位数都来自 Constants，页面中不要重复拼字符串。
 */
export function formatPrice(price: number): string {
  return AppStrings.currencySymbol + price.toFixed(AppConfig.priceFractionDigits);
}

/**
 * 把数据库里保存的图片 key 转为 ArkUI 可用的图片资源。
 * - 预设图片：映射到 resources/base/media 下的 SVG；
 * - 网络图片：直接返回 URL；
 * - 其他情况：返回默认图，避免 Image 空白。
 */
export function getProductImage(imageKey: string): Resource | string {
  if (imageKey.startsWith('http://') || imageKey.startsWith('https://')) {
    return imageKey;
  }

  switch (imageKey) {
    case AppImages.book:
      return $r('app.media.goodsBook');
    case AppImages.digital:
      return $r('app.media.goodsDigital');
    case AppImages.daily:
      return $r('app.media.goodsDaily');
    case AppImages.sports:
      return $r('app.media.goodsSports');
    default:
      return $r('app.media.goodsDefault');
  }
}
