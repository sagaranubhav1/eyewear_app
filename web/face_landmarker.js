(function () {
  const MODEL =
    'https://storage.googleapis.com/mediapipe-models/face_landmarker/face_landmarker/float16/1/face_landmarker.task';
  const WASM = 'https://cdn.jsdelivr.net/npm/@mediapipe/tasks-vision@0.10.21/wasm';
  const MODULE = 'https://cdn.jsdelivr.net/npm/@mediapipe/tasks-vision@0.10.21/+esm';

  let landmarkerPromise = null;

  async function ensure() {
    if (!landmarkerPromise) {
      landmarkerPromise = (async function () {
        const vision = await import(MODULE);
        const fileset = await vision.FilesetResolver.forVisionTasks(WASM);
        return vision.FaceLandmarker.createFromOptions(fileset, {
          baseOptions: { modelAssetPath: MODEL, delegate: 'GPU' },
          runningMode: 'IMAGE',
          numFaces: 1,
        });
      })();
    }
    return landmarkerPromise;
  }

  function loadImage(dataUrl) {
    return new Promise(function (resolve, reject) {
      const image = new Image();
      image.onload = function () {
        resolve(image);
      };
      image.onerror = reject;
      image.src = dataUrl;
    });
  }

  window.LumenFaceLandmarker = {
    detectDataUrl: async function (dataUrl) {
      const landmarker = await ensure();
      const image = await loadImage(dataUrl);
      const result = landmarker.detect(image);
      if (!result.faceLandmarks || !result.faceLandmarks.length) {
        return JSON.stringify({ ok: false });
      }
      const points = result.faceLandmarks[0].map(function (point) {
        return [point.x, point.y];
      });
      return JSON.stringify({
        ok: true,
        width: image.width,
        height: image.height,
        points: points,
      });
    },
  };
})();
