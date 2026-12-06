import { NodeIO } from '@gltf-transform/core';
import { KHRONOS_EXTENSIONS, EXTMeshoptCompression } from '@gltf-transform/extensions';
import { dequantize } from '@gltf-transform/functions';
import { MeshoptDecoder } from 'meshoptimizer';

const [input, output] = process.argv.slice(2);
if (!input || !output) {
  throw new Error('Usage: node convert-tevy-glb.mjs <input.glb> <output.glb>');
}

await MeshoptDecoder.ready;
const io = new NodeIO()
  .registerExtensions([...KHRONOS_EXTENSIONS, EXTMeshoptCompression])
  .registerDependencies({ 'meshopt.decoder': MeshoptDecoder });

const document = await io.read(input);

// Meshopt is decoded during read. Remove its extension before writing a
// standard GLB, then restore quantized attributes to core glTF accessors.
for (const extension of document.getRoot().listExtensionsUsed()) {
  if (extension.extensionName === 'EXT_meshopt_compression') {
    extension.dispose();
  }
}
await document.transform(dequantize());
await io.write(output, document);
console.log(`Converted ${input} -> ${output}`);
