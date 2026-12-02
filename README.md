# 校园二手集市（HarmonyOS 期末大作业）

一个基于 ArkTS + ArkUI 的校园二手交易 App，覆盖课程作业要求的：
**组件导航、页面路由、带参跳转、RelationalStore 增删改查、Radio/Checkbox/Image/List/Grid、第三方 API、代码规范**。

## 1. 运行环境

- DevEco Studio 26.0.0
- HarmonyOS SDK API 26（HarmonyOS 7.0.0）
- 验证设备：Pura 90 Pro 模拟器（1256 × 2760）
- 无第三方依赖，不需要 API Key

## 2. 在 DevEco Studio 中运行

1. 使用 DevEco Studio 打开本目录（包含 `build-profile.json5` 的根目录）。
2. 等待 Sync 完成，SDK 选择 HarmonyOS 26.0.0。
3. 选择 `entry > default`，运行设备选择已启动的 Pura 90 Pro 模拟器。
4. 点击 Run。

说明：

- 首页首次打开是空列表，点击底部“发布”即可新增商品。
- 模拟器允许安装 unsigned HAP；如果使用真机，请在 DevEco 的
  `File > Project Structure > Signing Configs` 中勾选自动签名。
- 应用已在 `module.json5` 中声明 `ohos.permission.INTERNET`。

命令行构建（本机路径示例）：

```powershell
$env:DEVECO_SDK_HOME='D:\Huawei\DevEco Studio\sdk'
$env:NODE_HOME='D:\Huawei\DevEco Studio\tools\node'
$env:JAVA_HOME='D:\Huawei\DevEco Studio\jbr'
$env:PATH="$env:NODE_HOME;D:\Huawei\DevEco Studio\tools\ohpm\bin;$env:JAVA_HOME\bin;$env:PATH"
& 'D:\Huawei\DevEco Studio\tools\hvigor\bin\hvigorw.bat' --mode module -p product=default -p module=entry@default assembleHap --no-daemon
```

构建产物：

- `entry/build/default/outputs/default/entry-default-unsigned.hap`
- 已另存一份便于安装：`dist/CampusMarket-unsigned.hap`

安装并启动：

```powershell
hdc install -r dist/CampusMarket-unsigned.hap
hdc shell aa start -a EntryAbility -b com.example.campusmarket
```

## 3. 功能清单

- **首页**：商品网格/列表切换、关键词搜索、分类筛选、今日寄语卡片。
- **商品详情**：首页点击商品，通过 Navigation 组件导航传入 `productId`，详情页查库展示大图、价格、标题、成色、包邮、描述、卖家。
- **发布**：标题/价格输入框、多行描述、分类、成色 Radio、包邮 Checkbox、4 张预设本地图片选择；插入成功返回首页。
- **我的发布**：查询当前用户商品；长按商品弹出 AlertDialog 删除；编辑按钮带 `productId` 跳转编辑页；支持标记已售/重新上架。
- **编辑**：加载原数据回填，保存时 UPDATE，返回后列表自动刷新。
- **搜索与筛选**：标题 LIKE + 分类条件全部在数据库层执行。
- **第三方 API**：今日寄语调用 Hitokoto 公共接口，成功显示随机名言，失败显示“保持热爱，奔赴山海。/ 网络开小差了”兜底。
- **数据持久化**：RelationalStore，单例 RdbUtils，应用重启后数据保留。

## 4. 技术点与代码位置

| 要求 | 实现 |
|---|---|
| 组件导航 + 带参 | [Index.ets](entry/src/main/ets/pages/Index.ets) 中 `NavPathStack.pushPathByName`；[Detail.ets](entry/src/main/ets/pages/Detail.ets) 中 `NavDestination.onReady` 取 `ProductIdParams` |
| 页面路由 | Publish / Edit / MyPublish 使用 `router.pushUrl` / `router.back()` / `router.getParams()` |
| 数据库 CRUD | [RdbUtils.ets](entry/src/main/ets/database/RdbUtils.ets) |
| 商品表 | [Product.ets](entry/src/main/ets/model/Product.ets) |
| 全局常量 | [Constants.ets](entry/src/main/ets/common/Constants.ets) |
| 发布/编辑共用表单 | [ProductForm.ets](entry/src/main/ets/components/ProductForm.ets) |
| 第三方 API | [Index.ets](entry/src/main/ets/pages/Index.ets) 的 `loadQuote()`，地址在 `AppConfig.quoteApiUrl` |
| 生命周期 | Index：`aboutToAppear` / `onPageShow` / `aboutToDisappear`；MyPublish：`onPageShow`；Detail/Edit/Publish：`aboutToAppear`/`onReady` |

UI 组件覆盖：`Button`、`TextInput`、`TextArea`、`Radio`、`Checkbox`、`Image`、`List`、`Grid`、`Stack`、`Flex`。

## 5. 数据库表

表名：`product`

| 字段 | 类型 | 说明 |
|---|---|---|
| id | INTEGER PK AUTOINCREMENT | 主键 |
| title | TEXT | 标题 |
| price | REAL | 价格 |
| description | TEXT | 描述 |
| image | TEXT | 预设图片 key 或网络 URL |
| isSold | INTEGER | 0 在售 / 1 已售 |
| category | TEXT | 分类 |
| condition | TEXT | 全新 / 九成新 / 七成新 |
| isFreeShipping | INTEGER | 0/1 是否包邮 |
| sellerName | TEXT | 卖家，简化版固定为“我” |
| createdAt | INTEGER | 创建时间戳 |

旧版本数据库初始化时会通过 `ensureProductColumns()` 自动补充
`condition` 和 `isFreeShipping` 两列。

## 6. 实机验证记录

已在 Pura 90 Pro 模拟器上实际安装运行：

- hvigor 构建成功，HAP 成功安装并启动。
- 新建商品：日志 `RdbUtils insertProduct rowId=2`，返回首页后列表数量为 1。
- 详情：首页卡片点击进入 Navigation 详情页，标题、价格、描述、成色、包邮信息正确。
- 联系卖家：Toast “已发送联系请求”正常显示。
- 编辑：修改成色后 `updateProduct rows=1`，返回“我的发布”后立即更新。
- 标记已售：列表状态切换为“已售出”，按钮变为“重新上架”。
- 长按删除：弹出 AlertDialog，确认删除后列表变为空。
- 搜索：输入“数据结构”后查询到对应商品。
- 分类筛选：选择“数码电子”显示“没有找到相关商品”，恢复“全部”后商品重新出现。
- 数据持久化：强制停止并重新启动应用后，商品仍然存在。
- 第三方 API：多次成功获取随机名言；断网/接口异常时显示兜底文案。
- 组件导航与 Router 页面路由均已实际走通。

## 7. 验证截图

截图位于 [screenshots/](screenshots/)。

### 首页网格

![首页网格](screenshots/01-home-grid.png)

### 首页列表 + 今日寄语

![首页列表](screenshots/02-home-list.png)

### Navigation 商品详情

![商品详情](screenshots/03-detail-navigation.png)

### 联系卖家 Toast

![联系卖家](screenshots/04-contact-toast.png)

### 发布表单（Radio / Checkbox / 图片选择）

![发布表单](screenshots/05-publish-form.png)

### 我的发布

![我的发布](screenshots/06-my-publish.png)

### 编辑页回填

![编辑页](screenshots/07-edit-prefilled.png)

### 标记已售

![标记已售](screenshots/08-mark-sold.png)

### 长按删除确认框

![删除确认](screenshots/09-delete-dialog.png)

### 删除后空列表

![删除后](screenshots/10-delete-empty.png)

### 搜索

![搜索](screenshots/11-search.png)

### 分类空态

![分类空态](screenshots/12-filter-empty.png)

### 第三方 API 失败兜底

![名言兜底](screenshots/13-quote-fallback.png)

## 8. 实现说明

1. **Navigation 和 Router 同时保留**：首页 → 详情使用 `Navigation + NavPathStack` 组件导航和 `ProductIdParams` 传参；发布、编辑、我的发布仍使用 `router` 页面路由，覆盖课程中的两类跳转方式。
2. **RDB 读连接延迟**：RelationalStore 在 UPDATE 后极短时间内可能读到旧快照，因此我的发布页在页面重新显示/写操作完成后延迟 300ms 再查询（`AppConfig.rdbRefreshDelay`），保证列表即时更新。
3. **无 API Key**：今日寄语使用 `https://v1.hitokoto.cn/?encode=json`；HarmonyOS 使用 `@kit.NetworkKit` 的 `http` 请求，不是浏览器 `fetch`。
4. **图片**：发布页使用 4 张 `resources/base/media/goods*.svg` 预设图，数据库保存 key，由 `ProductUtils.getProductImage()` 转成 `$r` 资源。
5. `artifacts/` 是调试和 UI 自动化过程文件，正式提交前可以删除；`screenshots/` 和 `dist/` 可保留用于报告/演示。
