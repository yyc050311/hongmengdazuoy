import { AppConfig, AppImages, AppStrings } from '../common/Constants';
import { Product } from '../model/Product';

/** 相邻两件演示商品的发布时间间隔，保证首页按时间倒序时有稳定顺序 */
const demoTimeGap: number = 60 * 1000;

/**
 * 首次安装时写入的演示商品。
 * 五个分类各 2 件，共 10 件；其中机械键盘标记为已售，方便演示状态标签。
 *
 * 【讲解点】
 * - 演示数据只在这里定义，数据库层负责“是否需要写入”；
 * - 图片字段保存 key，不保存 Resource 对象；
 * - sellerName 使用默认卖家“我”，所以“我的发布”里也能直接管理这些商品；
 * - createdAt 依次向前递减一分钟，列表顺序稳定。
 */
export function createDemoProducts(): Product[] {
  const now: number = Date.now();
  return [
    // 教材书籍
    {
      id: 0,
      title: '高等数学（第七版）上册',
      price: 18.80,
      description: '考研复习用书，重点章节有少量铅笔笔记，无缺页。',
      image: AppImages.book,
      isSold: false,
      category: AppStrings.categories[0],
      condition: AppStrings.conditions[1],
      isFreeShipping: false,
      sellerName: AppConfig.defaultSellerName,
      createdAt: now
    },
    {
      id: 0,
      title: '大学英语四级真题',
      price: 12.90,
      description: '近五年真题，附听力音频二维码，答案完整。',
      image: AppImages.book,
      isSold: false,
      category: AppStrings.categories[0],
      condition: AppStrings.conditions[2],
      isFreeShipping: true,
      sellerName: AppConfig.defaultSellerName,
      createdAt: now - demoTimeGap
    },
    // 数码电子
    {
      id: 0,
      title: '蓝牙耳机',
      price: 59.00,
      description: '续航正常，充电盒有轻微划痕，附充电线。',
      image: AppImages.digital,
      isSold: false,
      category: AppStrings.categories[1],
      condition: AppStrings.conditions[1],
      isFreeShipping: true,
      sellerName: AppConfig.defaultSellerName,
      createdAt: now - demoTimeGap * 2
    },
    {
      id: 0,
      title: '机械键盘',
      price: 89.00,
      description: '青轴，手感清脆，宿舍使用声音较大，故出。',
      image: AppImages.digital,
      isSold: true,
      category: AppStrings.categories[1],
      condition: AppStrings.conditions[2],
      isFreeShipping: false,
      sellerName: AppConfig.defaultSellerName,
      createdAt: now - demoTimeGap * 3
    },
    // 生活用品
    {
      id: 0,
      title: '宿舍小台灯',
      price: 25.00,
      description: '三档亮度，USB 供电，灯罩无破损。',
      image: AppImages.daily,
      isSold: false,
      category: AppStrings.categories[2],
      condition: AppStrings.conditions[1],
      isFreeShipping: false,
      sellerName: AppConfig.defaultSellerName,
      createdAt: now - demoTimeGap * 4
    },
    {
      id: 0,
      title: '折叠收纳箱',
      price: 15.00,
      description: '买多了未使用，可折叠，容量约 45L。',
      image: AppImages.daily,
      isSold: false,
      category: AppStrings.categories[2],
      condition: AppStrings.conditions[0],
      isFreeShipping: true,
      sellerName: AppConfig.defaultSellerName,
      createdAt: now - demoTimeGap * 5
    },
    // 运动户外
    {
      id: 0,
      title: '羽毛球拍',
      price: 45.00,
      description: '碳素拍，已换手胶，送两个训练球。',
      image: AppImages.sports,
      isSold: false,
      category: AppStrings.categories[3],
      condition: AppStrings.conditions[2],
      isFreeShipping: false,
      sellerName: AppConfig.defaultSellerName,
      createdAt: now - demoTimeGap * 6
    },
    {
      id: 0,
      title: '瑜伽垫',
      price: 20.00,
      description: '加厚防滑，仅用过几次，已清洁。',
      image: AppImages.sports,
      isSold: false,
      category: AppStrings.categories[3],
      condition: AppStrings.conditions[1],
      isFreeShipping: true,
      sellerName: AppConfig.defaultSellerName,
      createdAt: now - demoTimeGap * 7
    },
    // 其他
    {
      id: 0,
      title: '校园风景明信片',
      price: 5.00,
      description: '一套 12 张，校园手绘风景，适合收藏。',
      image: AppImages.defaultImage,
      isSold: false,
      category: AppStrings.otherCategory,
      condition: AppStrings.conditions[0],
      isFreeShipping: false,
      sellerName: AppConfig.defaultSellerName,
      createdAt: now - demoTimeGap * 8
    },
    {
      id: 0,
      title: '手账贴纸',
      price: 8.50,
      description: '复古风贴纸包，共 6 张，未拆封。',
      image: AppImages.daily,
      isSold: false,
      category: AppStrings.otherCategory,
      condition: AppStrings.conditions[0],
      isFreeShipping: true,
      sellerName: AppConfig.defaultSellerName,
      createdAt: now - demoTimeGap * 9
    }
  ];
}
