import { NodeIO } from '@gltf-transform/core';
import { ALL_EXTENSIONS } from '@gltf-transform/extensions';
import { dequantize } from '@gltf-transform/functions';
import { MeshoptDecoder } from 'meshoptimizer';
import { stat } from 'node:fs/promises';

const input = process.env.RUNNER_TEMP + '/quad-rotor-recon-drone-source.glb';
const output = 'assets/quad-rotor-recon-drone.glb';

await MeshoptDecoder.ready;
const io = new NodeIO()
  .registerExtensions(ALL_EXTENSIONS)
  .registerDependencies({ 'meshopt.decoder': MeshoptDecoder });

const document = await io.read(input);
await document.transform(dequantize());

// Godot 4.5 does not import Basis/KTX2 textures from this asset.
// Keep the authentic mesh and material factors, but remove only its KTX2
// texture payloads so the GLB is portable and importable on Android.
for (const texture of document.getRoot().listTextures()) {
  texture.dispose();
}

for (const extension of document.getRoot().listExtensionsUsed()) {
  if (
    extension.extensionName === 'EXT_meshopt_compression' ||
    extension.extensionName === 'KHR_texture_basisu'
  ) {
    extension.dispose();
  }
}

await io.write(output, document);
const info = await stat(output);
if (info.size < 100000) {
  throw new Error('Converted GLB is unexpectedly small.');
}
const required = document.getRoot().listExtensionsRequired().map(e => e.extensionName);
if (required.includes('EXT_meshopt_compression') || required.includes('KHR_mesh_quantization')) {
  throw new Error('Unsupported required GLB extensions remain: ' + required.join(', '));
}
console.log('Converted GLB bytes:', info.size);
console.log('Remaining required extensions:', required);
