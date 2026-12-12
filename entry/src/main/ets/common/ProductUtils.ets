import { AppConfig, AppImages, AppStrings } from './Constants';

/**
 * 商品展示相关的工具函数。
 *
 * 【讲解点】
 * - formatPrice：统一金额格式，避免各页面重复拼接；
 * - getProductImage：数据库只存图片 key，展示时再映射到 $r 资源。
 */

/**
 * 把价格格式化成 ¥12.00 的形式。
 * 金额符号和小数位数都来自 Constants，页面中不要重复拼字符串。
 */
export function formatPrice(price: number): string {
  return AppStrings.currencySymbol + price.toFixed(AppConfig.priceFractionDigits);
}

/**
 * 【讲解点】图片 key 映射：
 * 数据库保存 book/digital/daily/sports 等字符串，而不是 Resource 对象；
 * 展示时用 switch 转成 $r('app.media.xxx')，网络 URL 则原样返回；
 * default 分支返回默认图，保证 Image 永远有内容。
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
