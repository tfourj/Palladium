// Adapted from Anomaly Rune showreel, MIT (see rune-fx/LICENSE).
use rune::compose::{Compositor, DeviceKey, Frame};
use rune::render::{EffectPhase, EffectSite, KIND_EFFECT};
use rune_fx::*;

use crate::State;

struct FxCache {
    device_key: DeviceKey,
    format: rune_gpu::TextureFormat,
    fx: FxRenderer,
    compiled_pipelines: usize,
}

#[derive(Default)]
pub struct Gfx {
    fx: Option<FxCache>,
    previous: [Option<(f32, f32)>; 2],
}

impl Compositor<State> for Gfx {
    fn animating(&self) -> bool {
        false
    }

    fn release_gpu(&mut self) {
        self.fx = None;
    }

    fn render(&mut self, f: &mut Frame<'_, State>) {
        let (device, queue, size) = (f.device, f.queue, f.size);
        let t = f.rt.t as f32;
        let mut at: Vec<u32> = Vec::new();
        let mut layers: Vec<FxLayer> = Vec::new();
        let mut placements: Vec<FxSlot> = Vec::new();
        {
            let paint = f.rt.paint_buffers_mut();
            for (n, i) in paint.instances.iter().enumerate() {
                if i.params[1] != KIND_EFFECT {
                    continue;
                }
                let k = i.params[3];
                let [x, y, w, h] = i.rect.map(|v| v / k);
                let r = i.radii.iter().fold(0.0f32, |a, v| a.max(v.abs())) / k;
                let j = usize::from(h > 46.0);
                let center = x + w * 0.5;
                let speed = self.previous[j]
                    .map(|(last, time)| {
                        ((center - last).abs() / (t - time).max(0.001) / w.max(1.0) / 5.0)
                            .clamp(0.0, 1.0)
                    })
                    .unwrap_or_default();
                self.previous[j] = Some((center, t));
                let held = i.uv[0].max(speed * 0.90);
                let opts = LensParams {
                    bevel: r * 0.6,
                    depth: 12.0,
                    dispersion: speed,
                    magnification: 1.12,
                    presence: held,
                    frost: 0.0,
                    shadow: 0.28,
                    rim: 0.7,
                    ..Default::default()
                };
                let l = Fx::lens(opts).on(Shape::rounded(x, y, w, h, r)).at(t);
                at.push(n as u32);
                layers.push(l);
                placements.push(FxSlot::default().scale(k).clip(i.clip, i.fade));
            }
        }
        let device_key = f.device_key();
        if self
            .fx
            .as_ref()
            .is_none_or(|c| c.device_key != device_key || c.format != f.format)
        {
            self.fx = None;
            let cache = f.pipeline_cache();
            let fx = FxRenderer::with_pipeline_cache(
                device,
                f.format,
                FxOptions { dither: true },
                cache.as_ref(),
            );
            self.fx = Some(FxCache {
                device_key,
                format: f.format,
                fx,
                compiled_pipelines: 0,
            });
        }
        let cache_entry = self.fx.as_mut().unwrap();
        let fx = &mut cache_entry.fx;
        fx.add_format(device, f.ui.layer_format());
        fx.set_srgb_blend(f.srgb_blend());
        fx.prepare_with_encoder(
            device,
            queue,
            f.encoder,
            &FxFrame {
                viewport: [size.0, size.1],
                scale: 1.0,
                layers: &layers,
                backdrop: None,
                sources: &[],
            },
            &placements,
        );
        let clear = f.rt.clear_color();
        f.prepare_ui();
        f.ui.draw_with_backdrop(
            f.encoder,
            f.target,
            clear,
            &mut |phase, s: &EffectSite<'_>| {
                // Effect indices follow paint order, so both render phases can look up the same slot.
                let Ok(k) = at.binary_search(&s.index) else {
                    return;
                };
                match phase {
                    EffectPhase::Backdrop(enc) => {
                        if let Some(bd) = s.backdrop {
                            fx.blur_backdrop(device, queue, enc, bd, k);
                        }
                    }
                    EffectPhase::Draw(pass) => fx.draw_layer_in(pass, s.format, s.origin, k),
                }
            },
        );
        let compiled = fx.compiled_pipeline_count();
        if compiled != cache_entry.compiled_pipelines {
            cache_entry.compiled_pipelines = compiled;
            f.note_pipeline_compiled();
        }
    }
}
