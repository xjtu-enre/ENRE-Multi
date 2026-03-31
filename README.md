# ENRE-Multi

ENRE-Multi 将 `java`、`cpp`、`ts` 三个分析器分支合并到同一个仓库中，同时保持各语言分析器实现彼此隔离，避免过度融合。

## 仓库结构

```text
analyzers/
  java/  # 从 java 分支导入
  cpp/   # 从 cpp 分支导入
  ts/    # 从 ts 分支导入
scripts/
  enre.ps1
  enre.sh
README.md
```

每个分析器都保留原有源码树、文档和语言特定配置，统一放在自己的子目录下。根目录冲突优先通过目录拆分解决，不直接互相覆盖。

## 统一入口

根目录下提供了一层很薄的分发脚本，只负责把命令转发到对应语言分析器。

PowerShell：

```powershell
./scripts/enre.ps1 build <java|cpp|ts>
./scripts/enre.ps1 run <java|cpp|ts> [分析器原生参数...]
```

Bash：

```bash
./scripts/enre.sh build <java|cpp|ts>
./scripts/enre.sh run <java|cpp|ts> [分析器原生参数...]
```

示例：

```powershell
./scripts/enre.ps1 build java
./scripts/enre.ps1 run java java D:\code\demo demo-project

./scripts/enre.ps1 build cpp
./scripts/enre.ps1 run cpp D:\code\demo-cpp demo-project

./scripts/enre.ps1 build ts
./scripts/enre.ps1 run ts -i D:\code\demo-ts -o D:\code\demo-ts\output.json
```

## 各分析器说明

`java`

- 位置：`analyzers/java`
- 原始文档：`analyzers/java/docs`
- 构建方式：Maven
- 运行方式：统一脚本优先使用 `target/` 下构建出的 jar；如果不存在，则回退到 `analyzers/java/jar/` 下已保存的版本化 jar

`cpp`

- 位置：`analyzers/cpp`
- 原始文档：`analyzers/cpp/docs`
- 构建方式：Maven
- 运行方式：统一脚本使用 `analyzers/cpp/target/` 下打包生成的 jar

`ts`

- 位置：`analyzers/ts`
- 原始文档：`analyzers/ts/docs`
- 构建方式：`npm install` 和 `npm run build`
- 运行方式：统一脚本转发到 `packages/enre-cli/lib/index.js`

## 原生入口

这次合并不重写各分析器内部逻辑。如果需要使用各自原本的工作流，可以直接进入对应子目录：

- Java：`analyzers/java/README.md`
- Cpp：`analyzers/cpp/README.md`
- TS：`analyzers/ts/README.md`

## 合并原则

- 各语言分析器实现按目录隔离，不混写内部实现。
- 根目录只增加轻量适配层，不重写核心逻辑。
- 统一能力仅限于仓库组织、命令分发和总说明文档。
