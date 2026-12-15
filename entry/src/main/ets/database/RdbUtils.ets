import { common } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { AppConfig, AppStrings, DbMessages } from '../common/Constants';
import { Product, ProductTable } from '../model/Product';
import { createDemoProducts } from './SeedData';

/** 数据库文件名，只在初始化时使用一次 */
const databaseName: string = 'campus_market.db';
/** PRAGMA table_info 返回列名所在的字段 */
const pragmaColumnName: string = 'name';

/** 元数据表：记录演示数据是否已经初始化过 */
const metaTableName: string = 'app_meta';
const metaKeyColumn: string = 'metaKey';
const metaValueColumn: string = 'metaValue';
const demoSeedKey: string = 'demoSeedVersion';
const demoSeedVersion: string = '1';
const metaCreateTableSql: string =
  `CREATE TABLE IF NOT EXISTS ${metaTableName} (` +
    `${metaKeyColumn} TEXT PRIMARY KEY NOT NULL, ` +
    `${metaValueColumn} TEXT NOT NULL` +
  `)`;

/**
 * RelationalStore 单例封装。
 *
 * 使用方式：
 * 1. 在 EntryAbility 或页面 aboutToAppear 中调用 init(context)；
 * 2. 再调用 insert/update/delete/query 等方法完成 CRUD。
 *
 * 所有方法均为异步，调用方需要 await 或 .then() 处理结果。
 *
 * 【录屏讲解点】
 * - init / openStore：打开数据库并建表；
 * - ensureProductColumns：旧表自动补列；
 * - insertProduct / updateProduct / deleteProduct：完整 CRUD；
 * - getProductsByFilter：关键词 LIKE + 分类 equalTo + 时间排序；
 * - queryProducts：ResultSet 遍历与关闭；
 * - seedDemoDataIfNeeded：首次安装补齐演示数据，app_meta 保证只执行一次。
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
   * 【讲解点】初始化数据库并创建 product 表。
   * - rdbStore 已存在时直接返回；
   * - initTask 防止多个页面同时初始化；
   * - 初始化失败时清空 initTask，允许下一次重试。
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

  /**
   * 【讲解点】打开数据库：
   * 数据库名 campus_market.db，securityLevel 为 S1；
   * 建表使用 CREATE TABLE IF NOT EXISTS，随后检查旧表字段。
   */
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
    await store.executeSql(metaCreateTableSql);
    this.rdbStore = store;

    // 演示数据只在新安装或分类缺失时补齐，失败后清空 rdbStore 允许下次重试
    try {
      await this.seedDemoDataIfNeeded();
    } catch (error) {
      this.rdbStore = null;
      throw error as Error;
    }
  }

  /**
   * 【讲解点】首次运行时补齐演示商品：
   * - app_meta 中已有 demoSeedVersion，说明已经初始化过，直接返回；
   * - 逐个检查五个分类，只为“一个商品都没有”的分类写入 2 件演示数据；
   * - 写入和标记在同一个事务里完成，避免只插入一半；
   * - 标记一旦落库，即使用户之后删除商品，重启也不会再自动写回，删除结果得以保留。
   */
  private async seedDemoDataIfNeeded(): Promise<void> {
    const seededVersion: string = await this.readMeta(demoSeedKey);
    if (seededVersion.length > 0) {
      return;
    }

    const existingProducts: Product[] = await this.getAllProducts();
    const existingCategories: string[] = [];
    existingProducts.forEach((product: Product) => {
      if (existingCategories.indexOf(product.category) < 0) {
        existingCategories.push(product.category);
      }
    });

    const missingCategories: string[] = [];
    AppStrings.categories.forEach((category: string) => {
      if (existingCategories.indexOf(category) < 0) {
        missingCategories.push(category);
      }
    });

    const store: relationalStore.RdbStore = this.requireStore();
    if (missingCategories.length === 0) {
      // 已有数据的旧安装：只记录标记，不重复插入
      await this.writeMeta(demoSeedKey, demoSeedVersion);
      return;
    }

    const demoProducts: Product[] = createDemoProducts();
    store.beginTransaction();
    try {
      for (const product of demoProducts) {
        if (missingCategories.indexOf(product.category) >= 0) {
          await this.insertProduct(product);
        }
      }
      await this.writeMeta(demoSeedKey, demoSeedVersion);
      store.commit();
      console.info(`[CampusMarket] 演示数据初始化完成，补充分类数=${missingCategories.length}`);
    } catch (error) {
      store.rollBack();
      throw error as Error;
    }
  }

  /** 读取元数据；不存在时返回空字符串 */
  private async readMeta(key: string): Promise<string> {
    const resultSet: relationalStore.ResultSet = await this.requireStore().querySql(
      `SELECT ${metaValueColumn} FROM ${metaTableName} WHERE ${metaKeyColumn} = ?`,
      [key]
    );
    try {
      if (resultSet.goToNextRow()) {
        return resultSet.getString(resultSet.getColumnIndex(metaValueColumn));
      }
      return '';
    } finally {
      resultSet.close();
    }
  }

  /** 写入或覆盖一条元数据 */
  private async writeMeta(key: string, value: string): Promise<void> {
    await this.requireStore().executeSql(
      `INSERT OR REPLACE INTO ${metaTableName} ` +
      `(${metaKeyColumn}, ${metaValueColumn}) VALUES (?, ?)`,
      [key, value]
    );
  }

  /**
   * 【讲解点】旧表迁移：
   * CREATE TABLE IF NOT EXISTS 不会给旧表补列，所以先用 PRAGMA table_info 读列名；
   * 如果缺少 condition 或 isFreeShipping，就执行 ALTER TABLE 补齐，旧数据不丢。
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
   * 【讲解点】新增：buildInsertValues 组装 ValuesBucket，
   * 再调用 RdbStore.insert；返回值是 SQLite 自增主键。
   * @returns 新商品的自增 id
   */
  async insertProduct(product: Product): Promise<number> {
    const values: relationalStore.ValuesBucket = this.buildInsertValues(product);
    const rowId: number = await this.requireStore().insert(ProductTable.tableName, values);
    console.info(`[CampusMarket] RdbUtils insertProduct rowId=${rowId}`);
    return rowId;
  }

  /**
   * 【讲解点】更新：RdbPredicates.equalTo(id) 定位记录，
   * ValuesBucket 只包含可编辑字段，不修改 createdAt。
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
   * 【讲解点】删除：同样用 id 谓词定位，不执行手写 SQL。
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
   * 【讲解点】首页联合查询：标题关键词 + 分类 + 排序。
   * - 关键词：predicates.like(title, '%关键词%')
   * - 分类：predicates.equalTo(category, 分类)
   * - 排序：最新发布按 createdAt 倒序，价格排序按 price 升序/降序
   * 两个条件同时存在时默认按 AND 组合；空字符串表示不限制该条件。
   */
  async getProductsByFilter(keyword: string, categoryFilter: string,
    sortType: string = AppConfig.sortLatest): Promise<Product[]> {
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

    if (sortType === AppConfig.sortPriceAsc) {
      predicates.orderByAsc(ProductTable.price);
    } else if (sortType === AppConfig.sortPriceDesc) {
      predicates.orderByDesc(ProductTable.price);
    } else {
      predicates.orderByDesc(ProductTable.createdAt);
    }
    return await this.queryProducts(predicates);
  }

  /**
   * 【讲解点】查询结果转换：
   * RdbStore.query 返回 ResultSet，需要 goToNextRow 逐行读取；
   * 无论成功还是异常，finally 中都必须 close，避免游标和资源泄漏。
   */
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

  /**
   * 【讲解点】SQLite 布尔值转换：
   * 数据库 isSold/isFreeShipping 存 INTEGER，读取时用 === 1 转回 boolean。
   */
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

  /**
   * 【讲解点】ValuesBucket 组装：
   * 列名全部来自 ProductTable；boolean 写入前转成 0/1；
   * 更新时不包含 createdAt，避免覆盖原发布时间。
   */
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
