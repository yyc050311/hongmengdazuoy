import { common } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { DbMessages } from '../common/Constants';
import { Product, ProductTable } from '../model/Product';

/** 数据库文件名，只在初始化时使用一次 */
const databaseName: string = 'campus_market.db';
/** PRAGMA table_info 返回列名所在的字段 */
const pragmaColumnName: string = 'name';

/**
 * RelationalStore 单例封装。
 *
 * 使用方式：
 * 1. 在 EntryAbility 或页面 aboutToAppear 中调用 init(context)；
 * 2. 再调用 insert/update/delete/query 等方法完成 CRUD。
 *
 * 所有方法均为异步，调用方需要 await 或 .then() 处理结果。
 */
export class RdbUtils {
  private static readonly instance: RdbUtils = new RdbUtils();

  /** 真正的数据库连接，初始化完成前为 null */
  private rdbStore: relationalStore.RdbStore | null = null;
  /** 防止多个页面同时初始化，复用同一个 Promise */
  private initTask: Promise<void> | null = null;

  private constructor() {
  }

  /** 获取全局唯一实例 */
  static getInstance(): RdbUtils {
    return RdbUtils.instance;
  }

  /**
   * 初始化数据库并创建 product 表。
   * 重复调用是安全的：已经初始化完成时会直接返回。
   */
  async init(context: common.Context): Promise<void> {
    if (this.rdbStore !== null) {
      return;
    }
    if (this.initTask === null) {
      this.initTask = this.openStore(context);
    }
    try {
      await this.initTask;
    } catch (error) {
      // 初始化失败时清空任务，允许下一次调用重试
      this.initTask = null;
      // ArkTS 要求 throw 的值必须是 Error 类型，不能直接抛出任意类型
      throw error as Error;
    }
  }

  /** 打开数据库并执行建表 SQL */
  private async openStore(context: common.Context): Promise<void> {
    const config: relationalStore.StoreConfig = {
      name: databaseName,
      // S1 表示低敏感度数据，符合校园二手商品的作业场景
      securityLevel: relationalStore.SecurityLevel.S1
    };
    const store: relationalStore.RdbStore = await relationalStore.getRdbStore(context, config);
    await store.executeSql(ProductTable.createTableSql);
    // 兼容已经用旧版本建过表的设备：CREATE TABLE IF NOT EXISTS 不会补新列
    await this.ensureProductColumns(store);
    this.rdbStore = store;
  }

  /**
   * 检查 product 表是否包含新增字段。
   * 旧版本数据库只有基础字段时，通过 ALTER TABLE 补齐，已有数据不会丢失。
   */
  private async ensureProductColumns(store: relationalStore.RdbStore): Promise<void> {
    const resultSet: relationalStore.ResultSet =
      await store.querySql(`PRAGMA table_info(${ProductTable.tableName})`);
    const columnNames: string[] = [];
    try {
      const nameIndex: number = resultSet.getColumnIndex(pragmaColumnName);
      while (resultSet.goToNextRow()) {
        columnNames.push(resultSet.getString(nameIndex));
      }
    } finally {
      resultSet.close();
    }

    if (columnNames.indexOf(ProductTable.condition) < 0) {
      await store.executeSql(
        `ALTER TABLE ${ProductTable.tableName} ADD COLUMN ` +
        `${ProductTable.condition} TEXT NOT NULL DEFAULT ''`
      );
    }
    if (columnNames.indexOf(ProductTable.isFreeShipping) < 0) {
      await store.executeSql(
        `ALTER TABLE ${ProductTable.tableName} ADD COLUMN ` +
        `${ProductTable.isFreeShipping} INTEGER NOT NULL DEFAULT 0`
      );
    }
  }

  /** 确保数据库已经初始化，否则给出明确错误 */
  private requireStore(): relationalStore.RdbStore {
    if (this.rdbStore === null) {
      throw new Error(DbMessages.notInitialized);
    }
    return this.rdbStore;
  }

  /**
   * 新增商品。
   * @returns 新商品的自增 id
   */
  async insertProduct(product: Product): Promise<number> {
    const values: relationalStore.ValuesBucket = this.buildInsertValues(product);
    const rowId: number = await this.requireStore().insert(ProductTable.tableName, values);
    console.info(`[CampusMarket] RdbUtils insertProduct rowId=${rowId}`);
    return rowId;
  }

  /**
   * 根据商品 id 更新商品信息。
   * 注意：不会修改 createdAt，保证发布时间不变。
   * @returns 受影响的行数
   */
  async updateProduct(product: Product): Promise<number> {
    if (product.id <= 0) {
      throw new Error(DbMessages.updateIdInvalid);
    }
    const predicates: relationalStore.RdbPredicates =
      new relationalStore.RdbPredicates(ProductTable.tableName);
    predicates.equalTo(ProductTable.id, product.id);
    const values: relationalStore.ValuesBucket = this.buildUpdateValues(product);
    const rows: number = await this.requireStore().update(values, predicates);
    console.info(`[CampusMarket] RdbUtils updateProduct id=${product.id} rows=${rows}`);
    return rows;
  }

  /**
   * 根据 id 删除商品。
   * @returns 受影响的行数，0 表示没有找到该商品
   */
  async deleteProduct(id: number): Promise<number> {
    const predicates: relationalStore.RdbPredicates =
      new relationalStore.RdbPredicates(ProductTable.tableName);
    predicates.equalTo(ProductTable.id, id);
    return await this.requireStore().delete(predicates);
  }

  /**
   * 修改商品售出状态。
   * @param isSold true 表示已售出，false 表示重新上架
   * @returns 受影响的行数
   */
  async updateSoldStatus(id: number, isSold: boolean): Promise<number> {
    const values: relationalStore.ValuesBucket = {};
    values[ProductTable.isSold] = isSold ? 1 : 0;

    const predicates: relationalStore.RdbPredicates =
      new relationalStore.RdbPredicates(ProductTable.tableName);
    predicates.equalTo(ProductTable.id, id);
    return await this.requireStore().update(values, predicates);
  }

  /**
   * 查询全部商品，按发布时间倒序。
   */
  async getAllProducts(): Promise<Product[]> {
    return await this.getProductsByFilter('', '');
  }

  /**
   * 根据 id 查询单个商品，供详情页使用。
   */
  async getProductById(id: number): Promise<Product | null> {
    const predicates: relationalStore.RdbPredicates =
      new relationalStore.RdbPredicates(ProductTable.tableName);
    predicates.equalTo(ProductTable.id, id);

    const products: Product[] = await this.queryProducts(predicates);
    if (products.length === 0) {
      return null;
    }
    return products[0];
  }

  /**
   * 查询某个卖家的全部商品，供“我的发布”页面使用。
   */
  async getProductsBySeller(sellerName: string): Promise<Product[]> {
    const predicates: relationalStore.RdbPredicates =
      new relationalStore.RdbPredicates(ProductTable.tableName);
    predicates.equalTo(ProductTable.sellerName, sellerName);
    predicates.orderByDesc(ProductTable.createdAt);
    return await this.queryProducts(predicates);
  }

  /**
   * 按标题模糊搜索；关键词为空时返回全部商品。
   */
  async searchProducts(keyword: string): Promise<Product[]> {
    return await this.getProductsByFilter(keyword, '');
  }

  /**
   * 首页联合查询：标题关键词 + 分类。
   * 两个条件同时存在时按 AND 组合；传入空字符串表示不限制该条件。
   */
  async getProductsByFilter(keyword: string, categoryFilter: string): Promise<Product[]> {
    const trimmedKeyword: string = keyword.trim();
    const trimmedCategory: string = categoryFilter.trim();

    const predicates: relationalStore.RdbPredicates =
      new relationalStore.RdbPredicates(ProductTable.tableName);

    if (trimmedKeyword.length > 0) {
      // 使用参数化的 LIKE，避免把用户输入直接拼进 SQL
      predicates.like(ProductTable.title, `%${trimmedKeyword}%`);
    }
    if (trimmedCategory.length > 0) {
      predicates.equalTo(ProductTable.category, trimmedCategory);
    }

    predicates.orderByDesc(ProductTable.createdAt);
    return await this.queryProducts(predicates);
  }

  /** 执行查询并把 ResultSet 转成 Product 数组 */
  private async queryProducts(predicates: relationalStore.RdbPredicates): Promise<Product[]> {
    const resultSet: relationalStore.ResultSet =
      await this.requireStore().query(predicates, ProductTable.allColumns);
    const products: Product[] = [];
    try {
      while (resultSet.goToNextRow()) {
        products.push(this.readProduct(resultSet));
      }
    } finally {
      // ResultSet 用完必须关闭，避免资源泄漏
      resultSet.close();
    }
    return products;
  }

  /** 从当前结果行读取一个 Product 对象 */
  private readProduct(resultSet: relationalStore.ResultSet): Product {
    const product: Product = {
      id: resultSet.getLong(resultSet.getColumnIndex(ProductTable.id)),
      title: resultSet.getString(resultSet.getColumnIndex(ProductTable.title)),
      price: resultSet.getDouble(resultSet.getColumnIndex(ProductTable.price)),
      description: resultSet.getString(resultSet.getColumnIndex(ProductTable.description)),
      image: resultSet.getString(resultSet.getColumnIndex(ProductTable.image)),
      isSold: resultSet.getLong(resultSet.getColumnIndex(ProductTable.isSold)) === 1,
      category: resultSet.getString(resultSet.getColumnIndex(ProductTable.category)),
      condition: resultSet.getString(resultSet.getColumnIndex(ProductTable.condition)),
      isFreeShipping:
        resultSet.getLong(resultSet.getColumnIndex(ProductTable.isFreeShipping)) === 1,
      sellerName: resultSet.getString(resultSet.getColumnIndex(ProductTable.sellerName)),
      createdAt: resultSet.getLong(resultSet.getColumnIndex(ProductTable.createdAt))
    };
    return product;
  }

  /** 插入时使用的字段集合：包含 createdAt */
  private buildInsertValues(product: Product): relationalStore.ValuesBucket {
    const values: relationalStore.ValuesBucket = this.buildUpdateValues(product);
    values[ProductTable.createdAt] = product.createdAt > 0 ? product.createdAt : Date.now();
    return values;
  }

  /** 更新时使用的字段集合：不包含 createdAt */
  private buildUpdateValues(product: Product): relationalStore.ValuesBucket {
    const values: relationalStore.ValuesBucket = {};
    values[ProductTable.title] = product.title.trim();
    values[ProductTable.price] = product.price;
    values[ProductTable.description] = product.description.trim();
    values[ProductTable.image] = product.image.trim();
    values[ProductTable.isSold] = product.isSold ? 1 : 0;
    values[ProductTable.category] = product.category;
    values[ProductTable.condition] = product.condition;
    values[ProductTable.isFreeShipping] = product.isFreeShipping ? 1 : 0;
    values[ProductTable.sellerName] = product.sellerName;
    return values;
  }
}
