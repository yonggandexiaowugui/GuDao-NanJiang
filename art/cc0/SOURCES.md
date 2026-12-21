# 敌人美术资源

下列两份原始资源均由作者以 [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) 发布。原件放在 Godot 忽略的 `art` 目录，游戏仅引用 `assets` 下的处理版。

## 野狼

- 作者 Quaternius。[Ultimate Animated Animal Pack](https://quaternius.com/packs/ultimateanimatedanimals.html)。
- 下载自 [Quaternius Showcase 的 Wolf.glb](https://github.com/trebeljahr/quaternius-showcase/blob/e47a86cdc6a7c57ea8c8e515602953da2e24c50e/public/glb/animals_pack/Wolf.glb)，[授权清单](https://github.com/trebeljahr/quaternius-showcase/blob/e47a86cdc6a7c57ea8c8e515602953da2e24c50e/LICENSES.md)。
- 本地 `qa-wolf.glb` 的 SHA-256 为 `8382f3d3b97e2338d2fd26190ddcc095d34d642d0e97105bda807ec87ccfd534`。
- 在项目根目录运行 `python art/prepare_wolf.py` 可重新导出 WildWolf.glb。沿用原网格、骨架、权重和其中八段动作，调整皮毛颜色与眼部发光。战斗代码负责选帧和移动。

## 玉眼石猴、石猴王

- [Mint 提供的 Monkey](https://mint.gg/free-3d-models/monkey) · [GLB 下载](https://mint.gg/free-3d-models/download/monkey.glb)。
- 本地 `monkey.glb` 的 SHA-256 为 `84e1286535d3a94a4fdb615babaedba9a19e1286af1cef117c2b9167ae795f19`。
- 运行 `blender -b --factory-startup --python-exit-code 1 -P art/prepare_macaque.py` 可重建 StoneMacaque.blend 和 StoneMacaque.glb。源模型为静态网格。项目增加减面、权重、骨骼、眼部定位、材质与动作。两个角色共享一份 GLB。

## 锯齿金蜈

沿用本项目的 15 节随动逻辑与战斗阶段，甲片、锯齿、口器、触须和步足由 `scripts/centipede_shell.gd` 生成并合批，没有第三方虫王模型。

以上命令会覆盖对应输出文件，手动改过的版本请先另存。

