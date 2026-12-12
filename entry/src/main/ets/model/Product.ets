/**
 * 商品实体，与 product 表一一对应。
 * 新建商品时 id 传 0，插入成功后由数据库自增生成真实 id。
 *
 * 【讲解点】ArkTS 用 interface 描述数据结构：
 * 字段名与表列名一致，页面、数据库之间可以直接传递 Product；
 * isSold / isFreeShipping 在内存中是 boolean，落库时再转 0/1。
 */
export interface Product {
  /** 主键，自增 */
  id: number;
  /** 商品标题 */
  title: string;
  /** 价格，数据库中使用 REAL 保存 */
  price: number;
  /** 商品描述 */
  description: string;
  /** 图片 key 或网络 URL */
  image: string;
  /** 是否已售出，数据库中使用 INTEGER 保存 0/1 */
  isSold: boolean;
  /** 商品分类，用于筛选 */
  category: string;
  /** 商品成色：全新 / 九成新 / 七成新 */
  condition: string;
  /** 是否支持包邮，数据库中使用 INTEGER 保存 0/1 */
  isFreeShipping: boolean;
  /** 发布者名称，简化版用固定值代替登录用户 */
  sellerName: string;
  /** 创建时间戳，用于列表倒序 */
  createdAt: number;
}

/** 商品详情、编辑页面共用的路由参数 */
export interface ProductIdParams {
  productId: number;
}

/** 详情页等待数据库返回、尚未找到商品时使用的空对象 */
export function createEmptyProduct(): Product {
  return {
    id: 0,
    title: '',
    price: 0,
    description: '',
    image: '',
    isSold: false,
    category: '',
    condition: '',
    isFreeShipping: false,
    sellerName: '',
    createdAt: 0
  };
}

/**
 * product 表的元数据。
 * 表名、列名和建表 SQL 集中维护，避免数据库代码中散落魔法字符串。
 */
export class ProductTable {
  static readonly tableName: string = 'product';

  static readonly id: string = 'id';
  static readonly title: string = 'title';
  static readonly price: string = 'price';
  static readonly description: string = 'description';
  static readonly image: string = 'image';
  static readonly isSold: string = 'isSold';
  static readonly category: string = 'category';
  static readonly condition: string = 'condition';
  static readonly isFreeShipping: string = 'isFreeShipping';
  static readonly sellerName: string = 'sellerName';
  static readonly createdAt: string = 'createdAt';

  /** 查询时统一返回的列 */
  static readonly allColumns: string[] = [
    ProductTable.id,
    ProductTable.title,
    ProductTable.price,
    ProductTable.description,
    ProductTable.image,
    ProductTable.isSold,
    ProductTable.category,
    ProductTable.condition,
    ProductTable.isFreeShipping,
    ProductTable.sellerName,
    ProductTable.createdAt
  ];

  /**
   * 建表语句：
   * - id 使用 INTEGER PRIMARY KEY AUTOINCREMENT 自增；
   * - price 使用 REAL，支持小数；
   * - isSold / isFreeShipping 使用 INTEGER（0/1），因为 SQLite 没有原生布尔类型；
   * - createdAt 存时间戳，列表按它倒序即“最新发布优先”。
   */
  static readonly createTableSql: string =
    `CREATE TABLE IF NOT EXISTS ${ProductTable.tableName} (` +
      `${ProductTable.id} INTEGER PRIMARY KEY AUTOINCREMENT, ` +
      `${ProductTable.title} TEXT NOT NULL, ` +
      `${ProductTable.price} REAL NOT NULL DEFAULT 0, ` +
      `${ProductTable.description} TEXT NOT NULL DEFAULT '', ` +
      `${ProductTable.image} TEXT NOT NULL DEFAULT '', ` +
      `${ProductTable.isSold} INTEGER NOT NULL DEFAULT 0, ` +
      `${ProductTable.category} TEXT NOT NULL DEFAULT '', ` +
      `${ProductTable.condition} TEXT NOT NULL DEFAULT '', ` +
      `${ProductTable.isFreeShipping} INTEGER NOT NULL DEFAULT 0, ` +
      `${ProductTable.sellerName} TEXT NOT NULL DEFAULT '', ` +
      `${ProductTable.createdAt} INTEGER NOT NULL` +
    `)`;
}
