# 自定义包

这里存放项目自己维护的 Nix 包定义。包放在这里并不会自动安装到任何系统或用户环境；需要在相应的配置中引用它。

## 更新软件包

在仓库根目录任选一条命令：

```bash
just update-packages          # 只更新自打包的 Tern 和 Lark
just update-packages nixpkgs  # 同时执行 nix flake update nixpkgs，包含 Herdr
```

`herdr`、`herdr-core` 和 `herdr-desktop` 都来自 Nixpkgs。第二条命令会更新整个 `nixpkgs` 输入，不只影响 Herdr；具体版本取决于 nixos-unstable 的打包进度。

命令只更新版本记录，不安装软件，也不会提交或推送。检查差异后用 `just switch` 应用 Home Manager 配置。目前 `yang@home` 启用了 Tern，使用的是 Nixpkgs 的飞书（`feishu`），没有启用国际版 Lark。

`packages/update.sh` 通过官方 API 查询版本，跳过版本未变的包。新包下载并校验成功后，统一把版本、下载地址和 SHA-256 写入 `packages/sources.json`。新增自打包软件时，在脚本中加入对应的 `update` 调用，并在包定义中读取该文件。更新依赖 Bash、curl、jq 和 Nix。

## 配置原则

优先按用户安装；只有需要让一台主机的所有用户都能使用时，才考虑系统级安装：

1. **只给某个用户安装**：在 `parts/home.nix` 中找到对应的 Home Manager 配置（例如 `yang@home`），将包加入 `home.packages`。
2. **给单台主机的所有用户安装**：在 `hosts/<主机>/` 中将包加入 `environment.systemPackages`。
3. **多台主机需要相同的系统级安装**：将软件清单提取到 `modules/nixos/` 下的共享模块，再在 `parts/nixos.nix` 中把该模块加入需要它的主机的 `modules` 列表。`parts/nixos.nix` 负责组装主机配置，不直接维护软件清单。

## 在 Home Manager 用户配置中使用

例如，在 `parts/home.nix` 中某个用户配置的模块列表里添加模块：

```nix
({ pkgs, ... }: {
  home.packages = [
    (pkgs.callPackage ../packages/lark.nix { })
  ];
})
```

只需将包加入目标用户的 `home.packages`，即可限定该包只安装给这个用户。

## 在 NixOS 配置中使用

例如，要让 `home` 主机的所有用户都能使用该软件，在 `hosts/home/default.nix` 的现有配置中加入：

```nix
{ pkgs, ... }:

{
  environment.systemPackages = [
    (pkgs.callPackage ../../packages/lark.nix { })
  ];
}
```

如果多台主机都需要同样的配置，就把这段配置移到共享模块中，并按模块所在位置调整相对路径。

`pkgs.callPackage` 会根据包定义函数的参数自动传入 Nixpkgs 中的依赖。

## 包目录约定

简单的包可以直接放在此目录，例如 `packages/lark.nix`。包含本地安装文件或多个相关文件的包，建议使用独立目录，并以 `default.nix` 作为包定义入口：

```text
packages/
  sources.json
  update.sh
  lark.nix
  tern/
    default.nix
```

这种目录形式同样使用 `callPackage`，将路径指向包目录即可：

```nix
(pkgs.callPackage ../packages/tern { })
```

Nix 会自动读取目录中的 `default.nix`。引用包时应确认目标系统与包兼容；例如只支持 Linux x86_64 的软件，不要添加到不兼容的 Darwin 或 ARM 配置中。
