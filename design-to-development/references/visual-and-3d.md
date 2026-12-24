# Visual and 3D Collaboration Rules

This reference governs the division of responsibilities between `ui-ux-pro-max` and `threejs-skills` in product-grade implementation. They are external reference skills and never replace the fixed tech stack or domain standards.

## Trigger Matrix

| Input or Implementation Content | Must Load | Primary Responsibility |
| --- | --- | --- |
| Design images, screenshots, visual reproduction, layout, color, typography, motion, or accessibility | `ui-ux-pro-max` | Generate/check visual systems, identify visual facts and assumptions, fill in responsive and accessibility considerations |
| 3D, WebGL, Three.js, model loading, camera controls, shaders, post-processing, or 3D performance | Relevant `threejs-*` skill | Provide current Three.js APIs, implementation examples, common pitfalls, and performance bounds |
| 3D design image or immersive product slice | `ui-ux-pro-max` + relevant `threejs-*` skill | The former owns visual direction, the latter owns implementation — both are required |

## Mandatory Order

1. Use `ui-ux-pro-max` first to generate or verify visual references, including style, color, typography, hierarchy, motion, responsive, and accessibility constraints.
2. If 3D is involved, pick the `threejs-*` skills matching the implementation scope — such as `threejs-fundamentals`, `threejs-lighting`, `threejs-loaders`, `threejs-interaction`, `threejs-performance` — rather than loading everything indiscriminately.
3. Write visual decisions and Three.js implementation decisions into the design mapping, separating user-confirmed items, design-image facts, and implementation assumptions.
4. Keep the default frontend stack Vue 3 + Vite + TypeScript. Three.js plugs in as a capability inside Vue pages — never switch to React just because `threejs-react-three-fiber` exists.
5. 3D tasks must define a fallback for unavailable WebGL, `prefers-reduced-motion` behavior, keyboard/touch alternative controls, model load failure, and resource disposal strategy.
6. Verify 3D scene initial load, frame rate / draw calls, GPU / texture memory, model disposal, interaction feedback, and accessible alternative paths.

## Priority Among Reference Skills

- Visual direction, typography, color, motion, and visual accessibility: `ui-ux-pro-max` is the reference.
- Three.js API, WebGL/WebGPU, models, materials, lighting, interaction, and performance: the corresponding `threejs-*` skill is the reference.
- Page interaction reliability: `frontend-interaction-guidelines` still wins.
- Vue architecture and Vue testing: the corresponding Vue skills and this skill's fixed tech stack still win.
