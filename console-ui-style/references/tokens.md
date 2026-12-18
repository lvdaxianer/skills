# 字体字阶与 CSS 变量命名

## 字体

- 正文：系统无衬线栈 `-apple-system, "PingFang SC", "Microsoft YaHei", sans-serif`。
- 等宽（ID、UUID、JSON、时间戳、代码）：`ui-monospace, SFMono-Regular, Menlo, monospace`。

## 字阶（固定，不现场发挥）

| 用途 | 字号 | 字重 | 备注 |
|---|---|---|---|
| 英文小标签/面包屑 | 11px | 600 | 大写 + 字距 2px，主题强调色 |
| 辅助文字（时间/IP/次要说明） | 12px | 400 | 次要文字色 |
| 表格正文、卡片内容 | 13px | 400/600 | 正文主字号 |
| 表单字段、按钮 | 14px | 400/600 | |
| 页面标题 | 22px | 700 | |

行高：正文 1.5，表格行内 1.3。

## CSS 变量命名约定

色板推导完成后落成以下变量，全站只引用变量名：

```css
--sidebar-bg        /* 侧栏底色 */
--sidebar-text      /* 侧栏图标/文字 */
--sidebar-active    /* 侧栏选中项底色 */
--content-bg        /* 内容区底色 */
--card-bg           /* 卡片底色 */
--border            /* 细分隔线/边框 */
--accent            /* 强调色：按钮、选中、进度条、小标签 */
--accent-hi         /* accent 提亮：按钮 hover */
--accent-deep       /* accent 加深：按钮 active/按下，accent 底上的文字备选 */
--accent-soft       /* accent 极浅底：徽标、选中底色 */
--accent-ink        /* accent 底上的文字色（白或 accent-deep，按对比度选） */
--text-primary      /* 主文字 */
--text-secondary    /* 次要文字 */
--success           /* 成功 */
--warning           /* 警告 */
--danger            /* 失败 */
```

规则：

- 新增颜色先找现有变量，确实没有才添加，并在此登记表。
- 禁止在组件里写死色值；发现写死色值改为引用变量。
- 深色模式/第二套色板时只覆盖变量值，不改组件代码。
