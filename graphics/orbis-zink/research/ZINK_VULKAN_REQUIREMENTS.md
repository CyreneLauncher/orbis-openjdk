# Zink Vulkan requirements for the OpenCE capability gate

**Scope/status:** [UNKNOWN] The Mesa source commit used by the pinned OpenCE build could not be recovered. Therefore this is a requirements baseline from the current Mesa Zink documentation, not a claim that it exactly matches OpenCE's historical Mesa tree. Before using the numbers as a release gate, verify them against the selected Mesa checkout's `zink_check_requirements` implementation and profiles.

## How Zink decides its GL level

- [IMPLEMENTED_IN_SOURCE] Zink's reported feature level depends on both Zink's implemented features and the Vulkan driver's reported capabilities. Mesa documents the profiles in `VP_ZINK_requirements.json` and provides `src/gallium/drivers/zink/check_requirements/zink_check_requirements` to check a running driver against them.
- [UNKNOWN] The exact OpenCE Mesa implementation of `zink_check_requirements`, its profile JSON, and its GL version selection cannot be tied to an immutable Mesa revision yet.
- [INFERRED] A Vulkan version string alone is not sufficient. The target must expose the extension/feature structs, physical-device limits, format feature bits, and required presentation path used by that exact Zink version.

## Cumulative baseline through OpenGL 4.3

Every row adds requirements to all earlier rows. “Baseline” below is the official current documentation’s OpenGL 2.1 set.

| GL level | Vulkan features / extensions | Limits | Format and usage requirements | Source evidence / status |
|---|---|---|---|---|
| 2.1 baseline | Vulkan 1.0; features `logicOp`, `fillModeNonSolid`, `alphaToOne`, `shaderClipDistance`, `independentBlend`; extensions `VK_KHR_maintenance1`, `VK_KHR_maintenance5`, `VK_KHR_create_renderpass2`, `VK_KHR_imageless_framebuffer`, `VK_KHR_timeline_semaphore`, `VK_KHR_dynamic_rendering`, robustness2 with `nullDescriptor`, custom border color with `customBorderColorWithoutFormat`, provoking vertex, line rasterization with rectangular/Bresenham/smooth and their stippled variants, mutable-format swapchain, border-color swizzle, descriptor update template; `VK_KHR_external_memory` for DRI path; scalar block layout extension or Vulkan 1.2 feature | Additional baseline descriptor limits are not fully enumerated on the cited page; query exact source checker | Format/feature baseline also requires Vulkan's relevant format support; full per-format baseline must come from the selected tree's checker | [IMPLEMENTED_IN_SOURCE: current Mesa docs, not OpenCE-pinned] [UNKNOWN: target RADV] |
| 3.0 cumulative | Adds `VK_EXT_transform_feedback`, `VK_EXT_conditional_rendering` | — | `D32_SFLOAT` depth/stencil attachment; `D32_SFLOAT_S8_UINT` depth/stencil attachment plus sampled-image; `B10G11R11_UFLOAT_PACK32` color attachment | [IMPLEMENTED_IN_SOURCE: current Mesa docs] [UNKNOWN: target RADV] |
| 3.1 cumulative | No additional item listed in current page | `maxPerStageDescriptorSamplers >= 16`; `maxPerStageDescriptorUniformBuffers >= 13` | Inherits all previous requirements | [IMPLEMENTED_IN_SOURCE: current Mesa docs] [UNKNOWN: target RADV] |
| 3.2 cumulative | Features `depthClamp`, `geometryShader`, `shaderTessellationAndGeometryPointSize`; extension `VK_EXT_depth_clip_enable` | — | Inherits all previous requirements | [IMPLEMENTED_IN_SOURCE: current Mesa docs; docs caution some checks may not actually be verified] [UNKNOWN: target RADV] |
| 3.3 cumulative | Feature `dualSrcBlend`; extension `VK_EXT_vertex_attribute_divisor` or `VK_KHR_vertex_attribute_divisor` | `timestampComputeAndGraphics` | Vertex-buffer formats: `A2R10G10B10_UNORM_PACK32`, `A2B10G10R10_SNORM_PACK32`, `A2R10G10B10_SNORM_PACK32`, and the corresponding A2R/A2B 10:10:10:2 USCALED/SSCALED formats | [IMPLEMENTED_IN_SOURCE: current Mesa docs] [UNKNOWN: target RADV] |
| 4.0 cumulative | Features `sampleRateShading`, `tessellationShader`, `imageCubeArray`; extension `VK_KHR_maintenance2` | — | Uniform-texel-buffer support for `R32G32B32_SFLOAT/SINT/UINT` | [IMPLEMENTED_IN_SOURCE: current Mesa docs] [UNKNOWN: target RADV] |
| 4.1 cumulative | Feature `multiViewport` | `maxImageDimension1D/2D/Cube >= 16384`; `maxImageDimension3D >= 2048`; `maxImageArrayLayers >= 2048`; `maxViewports >= 16` | Inherits all previous requirements | [IMPLEMENTED_IN_SOURCE: current Mesa docs] [UNKNOWN: target RADV] |
| 4.2 cumulative | Extension `VK_EXT_image_2d_view_of_3d`; for Vulkan 1.2+, `shaderDrawParameters` in Vulkan 1.1 features, or `VK_KHR_shader_draw_parameters` for Vulkan 1.1 and below | Features `shaderStorageImageExtendedFormats`, `shaderStorageImageWriteWithoutFormat`, `vertexPipelineStoresAndAtomics`, `fragmentStoresAndAtomics` | Inherits all previous requirements | [IMPLEMENTED_IN_SOURCE: current Mesa docs] [UNKNOWN: target RADV] |
| 4.3 cumulative | `robustBufferAccess`; robust image access from `VK_EXT_robustness2`/`VK_KHR_robustness2` (`robustImageAccess2`) or core `robustImageAccess` | `maxPerStageDescriptorUniformBuffers >= 15`; `maxComputeWorkGroupInvocations >= 1024` | Sampled-image support for `R8G8B8A8_UNORM/SRGB`, `R16_UNORM`, `R16G16_UNORM`, `R16_SNORM`, `R16G16_SNORM` | [IMPLEMENTED_IN_SOURCE: current Mesa docs] [UNKNOWN: target RADV] |

## Workload-specific interpretation

- [IMPLEMENTED_IN_SOURCE] The installed PZ Build 42 JAR and media files were statically inspected in the prior project report. They contain compatibility-only calls (`glBegin/glEnd`, `glMatrixMode`, `glVertexPointer`, `glPushAttrib/glPopAttrib`) and GLSL 4.30/SSBO shader sources.
- [INFERRED] Full renderer compatibility therefore needs a desktop compatibility profile and at least the Zink/Vulkan feature level for the PZ paths actually used. The exact first-menu subset and whether all 4.3 shader paths execute before the first visible frame remain unknown.
- [UNKNOWN] No PS4 report exists for Vulkan core/extension support, queue families, descriptor limits, image/format usage, memory heaps, synchronization, GL version/profile, or Zink's actual advertised level.
- [NOT_IMPLEMENTED] This report does not create a Vulkan capability probe or run Zink.

## Required verification against the selected source tree

1. [NOT_IMPLEMENTED] Pin Mesa source and verify the OpenCE patch series plus local compatibility patch apply cleanly.
2. [NOT_IMPLEMENTED] Inspect that tree's `zink_check_requirements`, requirements JSON/profile, feature detection, and GL version advertisement. Record source SHA and exact lines.
3. [NOT_IMPLEMENTED] Build a target-side report for all Vulkan feature structures and extensions used by that checker, exact limits, per-format properties for the stated usage flags, queue families, memory heaps/types, driver/API versions, and WSI extensions.
4. [NOT_IMPLEMENTED] Run the exact Zink checker or a source-equivalent query on PS4 and record the context's `GL_VERSION`, `GLSL_VERSION`, profile mask, extensions, and Zink diagnostics.

## References

- [Mesa Zink feature requirements and checker](https://docs.mesa3d.org/drivers/zink.html#features), especially GL 2.1–4.3; dynamic page retrieved 2026-12-14. This is a current reference, not a pinned OpenCE dependency.
- [OpenCE build-mesa.sh at dcf1b836](https://github.com/iHaiDeeZ/OpenCE-PS4/blob/dcf1b836085829999a004afef86bb3c45d361642/scripts/build-mesa.sh#L18-L38), showing mutable `origin/ps4` checkout and Meson options.
- [OpenCE Mesa patch at dcf1b836](https://github.com/iHaiDeeZ/OpenCE-PS4/blob/dcf1b836085829999a004afef86bb3c45d361642/patches/mesa-opence.patch#L0-L19).
