// ───────────────────────────────────────────────────────────────
// MODULE: Shader Background
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
// Veil source: Sources/Veil/ShaderBackground.swift lines 8-1059
import AppKit
import Metal
import MetalKit
import SwiftUI

/// Full-window Metal shader backgrounds. The shaders compile from source when first used, so a
/// plain SwiftPM build needs no .metal build step, and a Mac without Metal falls back to the
/// Canvas effects in `animated-backgrounds.swift`.
enum OverlayShaderKind: Int32, CaseIterable, Sendable {
    case liquid = 0, silk, nebula, ink, rain
    case starfield, aurora, fog, synthwave

    /// Kinds with fine detail may draw at up to full resolution; the soft kinds look the same at
    /// half, and the GPU budget still decides frame by frame.
    var resolutionCeiling: CGFloat {
        let tokens = TranscriberTheme.ArtworkTokens.self
        return CGFloat(self == .starfield || self == .synthwave ? tokens.shaderScaleFull : tokens.shaderScaleStandard)
    }

    /// The Canvas version for a Mac without Metal or a failed compile.
    var fallback: AnimatedKind {
        switch self {
        case .rain: return .rain
        case .starfield: return .starfield
        case .fog: return .fog
        case .synthwave: return .synthwave
        default: return .aurora
        }
    }

    init?(_ kind: AnimatedKind) {
        switch kind {
        case .rain: self = .rain
        case .starfield: self = .starfield
        case .aurora: self = .aurora
        case .fog: self = .fog
        case .synthwave: self = .synthwave
        case .liquid: self = .liquid
        case .silk: self = .silk
        case .nebula: self = .nebula
        case .ink: self = .ink
        default: return nil
        }
    }
}

/// Matches `struct U` in the shader source field for field.
struct OverlayShaderUniforms {
    var c1: SIMD4<Float>
    var c2: SIMD4<Float>
    var accent: SIMD4<Float>
    var res: SIMD2<Float>
    var mouse: SIMD2<Float>
    var time: Float
    var urgency: Float
    var kind: Int32
    var pad: Float = -1
    var click: SIMD4<Float> = .zero
    var params0: SIMD4<Float> = .zero
    var params1: SIMD4<Float> = .zero
    var music: SIMD4<Float> = .zero
    var extra: SIMD4<Float> = .zero
    var light: Float = 1

    init(c1: SIMD4<Float>, c2: SIMD4<Float>, accent: SIMD4<Float>, res: SIMD2<Float>,
         mouse: SIMD2<Float>, time: Float, urgency: Float, kind: Int32,
         pad: Float = -1, light: Float = 1) {
        self.c1 = c1
        self.c2 = c2
        self.accent = accent
        self.res = res
        self.mouse = mouse
        self.time = time
        self.urgency = urgency
        self.kind = kind
        self.pad = pad
        self.light = light
    }
}

enum OverlayShaderPipelines {
    static let device: MTLDevice? = MTLCreateSystemDefaultDevice()
    private static var cachedPipeline: MTLRenderPipelineState??
    private static var queue: MTLCommandQueue?

    static var pipeline: MTLRenderPipelineState? {
        if let cachedPipeline { return cachedPipeline }
        guard let device else { return nil }
        let made = makePipeline(device: device)
        cachedPipeline = .some(made)
        return made
    }

    static var commandQueue: MTLCommandQueue? {
        if let queue { return queue }
        let made = device?.makeCommandQueue()
        queue = made
        return made
    }

    /// Compiles the shader source into a library. A compile error returns the thrown error so
    /// tests can name it and the layer can fall back to the Canvas effects.
    static func compiledLibrary(device: MTLDevice) throws -> MTLLibrary {
        try device.makeLibrary(source: source, options: nil)
    }

    static func makePipeline(device: MTLDevice) -> MTLRenderPipelineState? {
        do {
            let library = try compiledLibrary(device: device)
            let descriptor = MTLRenderPipelineDescriptor()
            descriptor.vertexFunction = library.makeFunction(name: "v_main")
            descriptor.fragmentFunction = library.makeFunction(name: "f_main")
            descriptor.colorAttachments[0].pixelFormat = .bgra8Unorm
            return try device.makeRenderPipelineState(descriptor: descriptor)
        } catch {
            NSLog("Overlay artwork shader compile failed: \(error)")
            return nil
        }
    }

    static func encode(_ encoder: MTLRenderCommandEncoder, _ uniforms: OverlayShaderUniforms) -> Bool {
        guard let pipeline else { return false }
        var copy = uniforms
        encoder.setRenderPipelineState(pipeline)
        encoder.setFragmentBytes(&copy, length: MemoryLayout<OverlayShaderUniforms>.stride, index: 0)
        encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
        return true
    }

    /// One frame drawn offscreen, for a still frame when the artwork is frozen or a render
    /// captures a theme snapshot.
    static func snapshot(_ uniforms: OverlayShaderUniforms, width: Int, height: Int) -> CGImage? {
        guard let device, pipeline != nil, let queue = commandQueue, width > 0, height > 0 else { return nil }
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .bgra8Unorm, width: width,
                                                                  height: height, mipmapped: false)
        descriptor.usage = [.renderTarget, .shaderRead]
        descriptor.storageMode = .shared
        guard let texture = device.makeTexture(descriptor: descriptor) else { return nil }
        let pass = MTLRenderPassDescriptor()
        pass.colorAttachments[0].texture = texture
        pass.colorAttachments[0].loadAction = .dontCare
        pass.colorAttachments[0].storeAction = .store
        var copy = uniforms
        copy.res = SIMD2(Float(width), Float(height))
        guard let command = queue.makeCommandBuffer(),
              let encoder = command.makeRenderCommandEncoder(descriptor: pass),
              encode(encoder, copy) else { return nil }
        encoder.endEncoding()
        command.commit()
        command.waitUntilCompleted()
        guard command.status == .completed else { return nil }
        var bytes = [UInt8](repeating: 0, count: width * height * 4)
        texture.getBytes(&bytes, bytesPerRow: width * 4, from: MTLRegionMake2D(0, 0, width, height), mipmapLevel: 0)
        let info = CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)
        guard let provider = CGDataProvider(data: Data(bytes) as CFData) else { return nil }
        return CGImage(width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: width * 4,
                       space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: info, provider: provider,
                       decode: nil, shouldInterpolate: true, intent: .defaultIntent)
    }

    static let source = """
    #include <metal_stdlib>
    using namespace metal;

    struct U { float4 c1; float4 c2; float4 accent; float2 res; float2 mouse; float time; float urgency; int kind; float pad; float4 click; float4 params0; float4 params1; float4 music; float4 extra; float light; };
    struct VOut { float4 pos [[position]]; float2 uv; };

    vertex VOut v_main(uint vid [[vertex_id]]) {
        float2 p = float2((vid << 1) & 2, vid & 2);
        VOut o;
        o.pos = float4(p * 2.0 - 1.0, 0.0, 1.0);
        o.uv = float2(p.x, 1.0 - p.y);
        return o;
    }

    // A sin-free hash: stays smooth at large inputs, where sin-based hashes turn blocky.
    float hash(float2 p) {
        float3 p3 = fract(float3(p.xyx) * 0.1031);
        p3 += dot(p3, p3.yzx + 33.33);
        return fract((p3.x + p3.y) * p3.z);
    }
    float noise(float2 p) {
        float2 i = floor(p), f = fract(p);
        float2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
        return mix(mix(hash(i), hash(i + float2(1, 0)), u.x), mix(hash(i + float2(0, 1)), hash(i + float2(1, 1)), u.x), u.y);
    }
    float fbm(float2 p) {
        // Each octave is rotated so the noise grid never lines up into visible squares.
        const float2x2 m = float2x2(0.8, 0.6, -0.6, 0.8);
        float v = 0.0, a = 0.5;
        for (int i = 0; i < 5; i++) { v += a * noise(p); p = m * p * 2.02 + 17.0; a *= 0.5; }
        return v;
    }

    // Slow domain-warped noise: molten colour folding into itself.
    // How far into the start a frame is: 0 before, a ring's radius and a fading envelope after.
    float goEnv(constant U &u, float decay) { return u.pad >= 0.0 ? exp(-u.pad * decay) * min(1.0, u.pad * 8.0) : 0.0; }
    float goRing(float2 p, constant U &u, float speed, float width) {
        if (u.pad < 0.0) return 0.0;
        float d = length(p) - u.pad * speed;
        return exp(-d * d / (width * width)) * goEnv(u, 1.2);
    }

    float3 liquid(float2 p, float t, constant U &u) {
        // As the start nears the folds draw in toward the middle.
        p *= 1.0 + 0.35 * u.urgency;
        float2 q = float2(fbm(p * 1.6 + t * 0.05), fbm(p * 1.6 + float2(5.2, 1.3) - t * 0.04));
        float2 r = float2(fbm(p * 1.6 + 3.0 * q + float2(1.7, 9.2) + t * 0.07),
                          fbm(p * 1.6 + 3.0 * q + float2(8.3, 2.8) + t * 0.06));
        float f = fbm(p * 1.6 + 3.0 * r);
        float3 col = mix(u.c1.rgb, u.c2.rgb, smoothstep(0.2, 0.8, f));
        col = mix(col, u.accent.rgb, smoothstep(0.5, 1.0, length(r)) * (0.35 + 0.3 * u.urgency));
        col *= 0.7 + 0.6 * f;
        // The start: a hot core and a ring of light pushing out through the liquid.
        col += u.accent.rgb * (goRing(p, u, 0.9, 0.12) * 0.7 + exp(-length(p) * 3.0) * goEnv(u, 2.0) * 0.6);
        return col;
    }

    // Flowing bands of light, like fabric catching a lamp.
    float3 silk(float2 p, float2 uv, float t, constant U &u) {
        float2 w = p;
        // The start: a ripple runs across the fabric from left to right.
        if (u.pad >= 0.0) {
            float front = -1.2 + u.pad * 1.5;
            float k = exp(-pow((p.x - front) * 3.5, 2.0)) * goEnv(u, 0.6);
            w.y += 0.09 * k * sin(p.x * 24.0 - u.pad * 10.0);
        }
        w.y += 0.18 * sin(w.x * 1.7 + t * 0.25) + 0.12 * fbm(w * 1.8 + t * 0.06);
        float b = sin(w.y * 8.0 + fbm(w * 1.4 + t * 0.07) * 5.0 - t * 0.2);
        float sheen = pow(0.5 + 0.5 * b, 5.0);
        float3 base = mix(u.c2.rgb, u.c1.rgb, smoothstep(0.0, 1.0, uv.y));
        float front = -1.2 + max(u.pad, 0.0) * 1.5;
        float lift = u.pad >= 0.0 ? exp(-pow((p.x - front) * 3.0, 2.0)) * goEnv(u, 0.6) : 0.0;
        return base + u.accent.rgb * sheen * (0.28 + 0.25 * u.urgency + 0.6 * lift) + u.c2.rgb * 0.25 * (0.5 + 0.5 * b);
    }

    // Gas clouds and stars; translucent so it can sit over an image.
    float4 nebula(float2 p, float2 frag, float t, constant U &u) {
        // Clouds gather toward the middle as the start nears.
        p *= 1.0 + 0.3 * u.urgency;
        float n = fbm(p * 2.0 + float2(t * 0.012, 0.0) + fbm(p * 3.0 - t * 0.015));
        float cloud = pow(n, 2.4) * 1.9;
        float3 col = mix(u.c2.rgb, u.accent.rgb, smoothstep(0.35, 0.8, n)) * cloud;
        float2 cell = floor(frag / 34.0);
        float h = hash(cell);
        if (h > 0.88) {
            float2 sp = (cell + float2(hash(cell + 3.1), hash(cell + 7.7))) * 34.0;
            float d = length(frag - sp);
            float tw = 0.55 + 0.45 * sin(t * (1.0 + h * 3.0) + h * 40.0);
            col += float3(1.0) * smoothstep(1.8, 0.0, d) * tw;
        }
        // The start: a star is born in the middle, with a shock ring.
        float birth = goEnv(u, 1.1);
        col += (float3(1.0) * exp(-length(p) * 12.0) * 0.8 + u.accent.rgb * exp(-length(p) * 3.0) * 0.35) * birth;
        col += u.accent.rgb * goRing(p, u, 0.8, 0.06);
        float a = clamp(max(cloud, max(col.r, max(col.g, col.b))), 0.0, 1.0);
        return float4(col, a);
    }

    // Drops of ink blooming in water, each fading as the next arrives.
    float3 ink(float2 p, float t, constant U &u) {
        float3 col = u.c1.rgb;
        for (int i = 0; i < 4; i++) {
            float period = 14.0;
            float local = t + float(i) * 3.5;
            float cyc = floor(local / period);
            float age = fract(local / period);
            float2 c = (float2(hash(float2(i, cyc)), hash(float2(cyc, i + 4))) - 0.5) * float2(1.2, 0.7);
            float d = length(p - c) + 0.18 * (fbm(p * 3.5 + float2(i * 7, cyc)) - 0.5);
            float rad = 0.55 * sqrt(age);
            float body = smoothstep(rad, rad - 0.2, d);
            float rim = smoothstep(0.06, 0.0, abs(d - rad)) * 0.6;
            float a = (body * 0.55 + rim * 0.35) * (1.0 - age) * smoothstep(0.0, 0.05, age);
            col = mix(col, (i % 2 == 0) ? u.c2.rgb : u.accent.rgb, a);
        }
        // The start: one big drop floods out from the middle, then slowly clears.
        if (u.pad >= 0.0) {
            float grow = sqrt(min(u.pad / 2.5, 1.0));
            float d = length(p) + 0.22 * (fbm(p * 3.0 + 11.0) - 0.5);
            float rad = 1.3 * grow;
            float body = smoothstep(rad, rad - 0.35, d) * 0.32;
            float rim = smoothstep(0.08, 0.0, abs(d - rad)) * 0.25;
            col = mix(col, u.c2.rgb, (body + rim) * exp(-max(u.pad - 2.0, 0.0) * 0.35));
        }
        return col;
    }

    // One sheet of falling streaks, in pixels (y down). Premultiplied brightness 0...1.
    float rainSheet(float2 px, float t, float h, float columns, float speed, float len, float keep, float seed) {
        px.x += px.y * 0.12;                                  // a slight slant
        float cw = h / columns;
        float col = floor(px.x / cw);
        float r = hash(float2(col, seed));
        if (r > keep) return 0.0;
        float x = (fract(px.x / cw) - 0.5) * cw;              // pixels from the column's centre
        float phase = fract(px.y / h * 0.9 - t * speed * (0.75 + 0.5 * r) + hash(float2(seed, col)));
        float body = phase < len ? phase / len : 0.0;          // brightest at the falling end
        return body * exp(-x * x * 0.9);
    }

    // Rain and soft city lights, see-through, for drawing over a picture. Heavier as the start nears.
    float4 rainfall(float2 frag, float t, constant U &u) {
        float h = u.res.y;
        float keep = 0.42 + 0.3 * u.urgency;
        float s = rainSheet(frag, t, h, 70.0, 1.05, 0.10, keep, 1.0) * 0.55
                + rainSheet(frag, t, h, 120.0, 1.5, 0.07, keep, 2.0) * 0.35
                + rainSheet(frag + 37.0, t, h, 45.0, 0.8, 0.13, keep * 0.7, 3.0) * 0.45;
        float3 rainCol = float3(0.80, 0.86, 0.98) * s * 0.32;
        float a = s * 0.32;
        // Bokeh: a few soft lights in the accent's warmth and the second colour, breathing slowly.
        float2 p = frag / h * 5.0;
        float2 cell = floor(p);
        float2 f = fract(p) - 0.5;
        float k = hash(cell + 11.0);
        if (k < 0.3) {
            float2 c = float2(hash(cell + 3.0), hash(cell + 7.0)) - 0.5;
            float rad = 0.18 + 0.2 * hash(cell + 5.0);
            float d = length(f - c * 0.5);
            float disc = smoothstep(rad, rad * 0.55, d) * (0.5 + 0.5 * sin(t * 0.6 + k * 40.0));
            float3 tone = mix(u.accent.rgb, u.c2.rgb + 0.25, step(0.15, k));
            rainCol += tone * disc * 0.10;
            a += disc * 0.10;
        }
        return float4(rainCol, min(a, 1.0));
    }

    // ---- Ported from the Canvas effects (AnimatedBackgrounds.swift), which drew them on the CPU every frame.
    // Sizes are in "design points": the Canvas versions' points on a 1117-point-tall screen, scaled to this one.

    // The start's flash: rises in an eighth of a second, fades over about two (FX.flare).
    float goFlare(constant U &u) { return (u.pad >= 0.0 && u.pad < 2.5) ? exp(-1.6 * u.pad) * min(1.0, u.pad * 8.0) : 0.0; }

    float3 hsv2rgb(float3 c) {
        float3 p = abs(fract(c.xxx + float3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
        return c.z * mix(float3(1.0), clamp(p - 1.0, 0.0, 1.0), c.y);
    }
    float3 rgb2hsv(float3 c) {
        float4 K = float4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
        float4 p = mix(float4(c.bg, K.wz), float4(c.gb, K.xy), step(c.b, c.g));
        float4 q = mix(float4(p.xyw, c.r), float4(c.r, p.yzx), step(p.x, c.r));
        float d = q.x - min(q.w, q.y);
        return float3(abs(q.z + (q.w - q.y) / (6.0 * d + 1e-10)), d / (q.x + 1e-10), q.x);
    }

    // A disc's coverage at distance d (pixels). A star smaller than a pixel is drawn a pixel wide but dimmer,
    // so faint stars stay faint at a low render scale instead of vanishing or flickering.
    float dotCover(float d, float radius) {
        float rad = max(radius, 0.7);
        return smoothstep(rad + 0.7, max(rad - 0.7, 0.0), d) * min(1.0, (radius * radius) / (rad * rad));
    }

    // One star per grid cell, at most: where it is (pixels), its radius and its twinkle.
    struct Star { float2 pos; float radius; float bright; bool on; };
    Star starIn(float2 cell, float cellPx, float design, float t) {
        Star s;
        s.on = hash(cell + 0.5) < 0.95;
        s.pos = (cell + float2(hash(cell + 3.1), hash(cell + 7.7))) * cellPx;
        s.radius = (0.6 + hash(cell + 5.3) * 1.8) * 0.5 * design;
        s.bright = 0.25 + 0.75 * (0.5 + 0.5 * sin(t * (0.6 + hash(cell + 9.1) * 2.2) + hash(cell + 2.7) * 6.28));
        return s;
    }

    // Twinkling stars; near the start they stretch into warp lines from the middle, then burst at the start.
    // See-through, over the picture behind.
    float4 starfield(float2 frag, float t, constant U &u) {
        float design = u.res.y / 1117.0;
        float cellPx = 80.0 * design;                    // about 260 stars on a 16:10 screen, like before
        float2 c = u.res * 0.5;
        float warp = u.urgency * u.urgency * 0.06 + goFlare(u) * 0.5;
        float3 tint = mix(float3(1.0), u.accent.rgb, 0.25);
        float light = 0.0;
        float2 base = floor(frag / cellPx);
        for (int j = -1; j <= 1; j++) {
            for (int i = -1; i <= 1; i++) {
                Star s = starIn(base + float2(i, j), cellPx, design, t);
                if (s.on) light += dotCover(length(frag - s.pos), s.radius) * s.bright;
            }
        }
        float streak = 0.0;
        if (warp > 0.004) {
            // A star at p draws a line from p to p + (p - c) * warp. Walk back along the ray from the middle to
            // find the stars whose lines could pass through this pixel.
            for (int k = 0; k <= 8; k++) {
                float tau = float(k) / 8.0;
                float2 cand = c + (frag - c) / (1.0 + warp * tau);
                Star s = starIn(floor(cand / cellPx), cellPx, design, t);
                if (!s.on) continue;
                float2 a = s.pos, b = s.pos + (s.pos - c) * warp;
                float2 ab = b - a;
                float h = clamp(dot(frag - a, ab) / max(dot(ab, ab), 1e-4), 0.0, 1.0);
                streak = max(streak, smoothstep(0.55 * design + 0.7, 0.0, length(frag - a - ab * h)));
            }
            streak *= min(0.7, 0.25 + warp * 2.0);
        }
        float a = clamp(light + streak, 0.0, 1.0);
        return float4(tint * a, a);
    }

    // Drifting curtains of light around the accent's hue. They sink and brighten as the start nears, and blaze up
    // when it starts. Light added to what's behind (alpha follows the light, so it shows over pictures too).
    float4 aurora(float2 frag, float t, constant U &u) {
        float r = max(u.res.x, u.res.y) * 0.5;
        float bright = 1.0 + 0.6 * u.urgency + 1.2 * goFlare(u);
        float hue = rgb2hsv(u.accent.rgb).x;
        const float shifts[4] = { 0.0, 0.27, 0.14, 0.43 };
        float3 col = float3(0.0);
        for (int i = 0; i < 4; i++) {
            float speed = 0.05 + 0.03 * float(i), phase = float(i) * 1.7;
            float2 centre = u.res * float2(0.5 + 0.38 * sin(t * speed + phase),
                                           0.42 - 0.14 * u.urgency + 0.3 * cos(t * speed * 1.3 + phase));
            float a = max(0.0, 1.0 - length(frag - centre) / r) * min(1.0, 0.42 * bright);
            col += hsv2rgb(float3(fract(hue + shifts[i]), 0.8, 0.92)) * a;
        }
        col = min(col, float3(1.0));
        return float4(col, max(col.r, max(col.g, col.b)));
    }

    // Fog banks drifting sideways. They thin as the start nears and part to the sides when it starts.
    float4 fog(float2 frag, float t, constant U &u) {
        float design = u.res.y / 1117.0;
        float thin = 1.0 - 0.6 * u.urgency;
        float part = u.pad >= 0.0 ? min(u.pad, 5.0) / 5.0 : 0.0;
        float apart = 1.0 - pow(1.0 - part, 3.0);
        float a = 0.0;
        for (int i = 0; i < 7; i++) {
            float fi = float(i);
            float speed = (6.0 + hash(float2(fi, 21.0)) * 10.0) * design;
            float bw = u.res.x * (0.6 + hash(float2(fi, 22.0)) * 0.6);
            float bh = u.res.y * (0.12 + hash(float2(fi, 23.0)) * 0.15);
            float span = u.res.x + bw;
            float x = fmod(hash(float2(fi, 24.0)) * span + t * speed, span) - bw;
            float mid = x + bw * 0.5 - u.res.x * 0.5;
            x += (mid < 0.0 ? -1.0 : 1.0) * u.res.x * 0.5 * apart;
            float y = u.res.y * (0.3 + hash(float2(fi, 25.0)) * 0.65);
            float2 d = (frag - float2(x + bw * 0.5, y)) / float2(bw * 0.5, bh * 0.5);
            float k = max(0.0, 1.0 - length(d)) * 0.12 * thin;
            a += k * (1.0 - a);
        }
        return float4(float3(a), a);   // white mist, premultiplied
    }

    // A striped sun setting over a neon grid: sky, stars, the sun and its glow, the ground's lines running to the
    // horizon, lines rolling toward the viewer, haze, and a darkening behind the text. The sun rises with the
    // build-up and flares at the start. Opaque.
    float4 synthwave(float2 frag, float t, constant U &u) {
        float design = u.res.y / 1117.0;
        float2 P = frag / design;                         // design points, y down
        float W = u.res.x / design, H = u.res.y / design, hor = H * 0.8;
        float flare = goFlare(u), up = u.urgency;
        float px = 1.0 / design;                          // one pixel, in design points
        float3 col;
        float r = min(W, H) * (0.3 + 0.005 * sin(t * 0.8));
        float2 sc = float2(W * 0.5, hor - r * (0.35 + 0.4 * up));
        if (P.y < hor) {
            float g = P.y / hor;
            float3 a = float3(0.05, 0.01, 0.14), b = float3(0.35, 0.04, 0.4), cc = float3(0.95, 0.25, 0.5);
            col = g < 0.5 ? mix(a, b, g * 2.0) : mix(b, cc, (g - 0.5) * 2.0);
            // Stars in the upper sky.
            if (P.y < hor * 0.6) {
                float cellPt = 88.0;
                float2 base = floor(P / cellPt);
                for (int j = -1; j <= 1; j++) {
                    for (int i = -1; i <= 1; i++) {
                        float2 cell = base + float2(i, j);
                        float2 sp = (cell + float2(hash(cell + 11.0), hash(cell + 12.0))) * cellPt;
                        if (sp.y > hor * 0.6) continue;
                        float tw = 0.2 + 0.6 * (0.5 + 0.5 * sin(t * (0.8 + hash(cell + 13.0) * 2.0) + hash(cell + 14.0) * 6.28));
                        col = mix(col, float3(1.0), dotCover(length(P - sp) * design, 0.8 * design) * tw);
                    }
                }
            }
            // The sun: horizontal gaps cut into its lower half scroll downward, and its pink glow shows through them.
            float d = length(P - sc);
            float gy0 = sc.y - r * 0.15 + fmod(t * 6.0, 22.0);
            float gap = 0.0;
            if (P.y >= gy0) {
                float k = floor((P.y - gy0) / 22.0);
                float local = P.y - gy0 - k * 22.0;
                gap = smoothstep(px, 0.0, local - (2.0 + (k + 1.0) * 2.4));
            }
            float disc = smoothstep(r + px, r - px, d) * (1.0 - gap);
            float sigma = (60.0 + 50.0 * up + 120.0 * flare) * 0.5;
            float outside = max(d - r, 0.0);
            float glow = d < r ? 0.9 : 0.9 * 0.5 * exp(-outside * outside / (2.0 * sigma * sigma));
            col = mix(col, float3(1.0, 0.3, 0.6), glow);
            float3 sun = mix(float3(1.0, 0.88, 0.3), float3(1.0, 0.2, 0.6), clamp((P.y - (sc.y - r)) / (2.0 * r), 0.0, 1.0));
            col = mix(col, sun, disc);
            // The flare: a white-hot burst of light from the sun.
            col += float3(1.0, 0.85, 0.7) * 0.55 * flare * max(0.0, 1.0 - length(P - sc) / (r * (1.2 + 1.4 * flare)));
        } else {
            float z = (P.y - hor) / max(H - hor, 1.0);   // 0 at the horizon, 1 at the bottom
            col = mix(float3(0.12, 0.0, 0.2), float3(0.02, 0.0, 0.05), z);
            float3 line = float3(0.3, 0.95, 1.0), haze = float3(0.2, 0.9, 1.0);
            // Lines from the vanishing point to the bottom edge, W/10 apart there.
            float atBottom = (P.x - W * 0.5) / max(z, 1e-3);
            float spacing = W / 10.0;
            float off = abs(atBottom / spacing - round(atBottom / spacing)) * spacing * z;   // design points across
            col = mix(col, haze, 0.35 * exp(-off * off / 18.0));
            col = mix(col, line, 0.75 * smoothstep(0.75 + px, 0.75 - px * 0.5, off));
            // Lines rolling toward the viewer: 16 of them, bunched near the horizon.
            float phase = fract(t * 0.45);
            float zi = pow(z, 1.0 / 2.6) * 16.0 - 1.0 + phase;
            for (int n = -1; n <= 1; n++) {
                float i = round(zi) + float(n);
                float zz = (i + 1.0 - phase) / 16.0;
                if (zz <= 0.0 || zz > 1.0) continue;
                float y = hor + (H - hor) * pow(zz, 2.6);
                float dy = abs(P.y - y);
                col = mix(col, haze, 0.35 * max(0.0, 1.0 - dy / 7.0));
                col = mix(col, line, 0.75 * smoothstep(0.75 + px, 0.75 - px * 0.5, dy));
            }
        }
        // Haze over the horizon line.
        float hz = max(0.0, 1.0 - abs(P.y - hor) / 40.0) * (0.35 + 0.25 * up + 0.4 * flare);
        col = mix(col, float3(1.0, 0.3, 0.7), hz);
        // Darken behind the text.
        col *= 1.0 - 0.45 * max(0.0, 1.0 - length(P - float2(W, H) * 0.5) / (max(W, H) * 0.45));
        return float4(col, 1.0);
    }

    fragment float4 f_main(VOut in [[stage_in]], constant U &u [[buffer(0)]]) {
        float2 uv = in.uv;
        float aspect = u.res.x / max(u.res.y, 1.0);
        float2 m = (u.mouse - 0.5) * float2(aspect, 1.0);
        // Parallax: the picture shifts a little against the cursor.
        float2 p = (uv - 0.5) * float2(aspect, 1.0) - m * 0.04;
        float t = u.time;
        float4 out;
        if (u.kind == 0) out = float4(liquid(p, t, u), 1.0);
        else if (u.kind == 1) out = float4(silk(p, uv, t, u), 1.0);
        else if (u.kind == 2) out = nebula(p, in.pos.xy, t, u);
        else if (u.kind == 3) out = float4(ink(p, t, u), 1.0);
        else if (u.kind == 5) out = starfield(in.pos.xy, t, u);
        else if (u.kind == 6) out = aurora(in.pos.xy, t, u);
        else if (u.kind == 7) out = fog(in.pos.xy, t, u);
        else if (u.kind == 8) out = synthwave(in.pos.xy, t, u);
        else out = rainfall(in.pos.xy, t, u);
        // A soft light that follows the cursor.
        float glow = exp(-length(p + m * 0.04 - m) * 3.5) * 0.07 * u.light;
        out.rgb += u.accent.rgb * glow * out.a;
        out.rgb *= 1.0 + 0.12 * u.urgency;
        out.rgb = min(out.rgb, float3(out.a));
        return out;
    }
    """
}

/// The two background colours, accent and cursor-light flag the shaders paint with, from the
/// theme's artwork palette.
struct OverlayShaderPalette {
    let c1: SIMD4<Float>
    let c2: SIMD4<Float>
    let accent: SIMD4<Float>
    let light: Float

    init(theme: OverlayTheme) {
        let artwork = theme.artwork
        c1 = Self.vector(artwork.rgb(for: .background))
        c2 = Self.vector(artwork.rgb(for: .backgroundSecondary))
        accent = Self.vector(artwork.rgb(for: .accent))
        light = theme.style.cursorLight ? 1 : 0
    }

    private static func vector(_ rgb: ThemeRGB) -> SIMD4<Float> {
        SIMD4(Float(rgb.red), Float(rgb.green), Float(rgb.blue), 1)
    }
}

/// Which renderer draws a shader effect: the Metal view, a still Metal frame, or the Canvas
/// fallback when Metal is missing or a compile failed.
enum OverlayShaderRendererChoice: Equatable {
    case metal
    case stillFrame
    case canvasFallback(AnimatedKind)

    static func choice(
        kind: OverlayShaderKind,
        quality: OverlayArtworkQuality,
        pipelineAvailable: Bool,
        animate: Bool,
        reduceMotion: Bool,
        frozenNow: Date?
    ) -> OverlayShaderRendererChoice {
        guard pipelineAvailable else { return .canvasFallback(kind.fallback) }
        if frozenNow != nil { return .stillFrame }
        if quality == .still || !animate || reduceMotion { return .canvasFallback(kind.fallback) }
        return .metal
    }
}

/// Keeps the shader's GPU time inside a budget by stepping the render scale down on slow frames
/// and back up after cheap ones. A machine that stays slow at the floor drops to the static
/// fallback instead of dropping frames.
struct OverlayShaderScaleController: Equatable {
    private let floorScale: CGFloat = CGFloat(TranscriberTheme.ArtworkTokens.shaderScaleFloor)
    private let standardScale: CGFloat = CGFloat(TranscriberTheme.ArtworkTokens.shaderScaleStandard)
    private let fullScale: CGFloat = CGFloat(TranscriberTheme.ArtworkTokens.shaderScaleFull)

    private(set) var ceiling: CGFloat
    private(set) var scale: CGFloat
    private(set) var wantsStaticFallback = false
    private var cheapSince: Double?

    init(ceiling: CGFloat = CGFloat(TranscriberTheme.ArtworkTokens.shaderScaleStandard)) {
        let clamped = min(max(ceiling, floorScale), fullScale)
        self.ceiling = clamped
        self.scale = min(clamped, max(floorScale, standardScale))
    }

    mutating func setCeiling(_ newCeiling: CGFloat) {
        ceiling = min(max(newCeiling, floorScale), fullScale)
        if scale > ceiling {
            scale = ceiling
        }
    }

    /// Feeds one measured frame time in milliseconds. Returns true when the scale changed or the
    /// controller asked for the static fallback.
    mutating func update(frameTimeMilliseconds milliseconds: Double, now: Double) -> Bool {
        let tokens = TranscriberTheme.ArtworkTokens.self
        guard milliseconds.isFinite, milliseconds > 0 else { return false }
        if OverlayArtworkQuality.tier(forFrameTimeMilliseconds: milliseconds) != .full {
            cheapSince = nil
            if scale > floorScale {
                let budget = tokens.shaderSlowFrameMs
                let fit = CGFloat((budget * 0.8 / milliseconds).squareRoot())
                scale = max(floorScale, min(scale * min(0.85, max(0.6, fit)), ceiling))
                return true
            }
            if !wantsStaticFallback {
                wantsStaticFallback = true
                return true
            }
            return false
        }
        if milliseconds < tokens.shaderCheapFrameMs {
            guard let since = cheapSince else {
                cheapSince = now
                return false
            }
            guard now - since >= 2, scale < ceiling else { return false }
            scale = min(ceiling, scale / 0.9)
            cheapSince = now
            return true
        }
        cheapSince = nil
        return false
    }
}

/// The shader layer in the overlay background. It draws live with Metal, draws one frozen frame
/// when the artwork is frozen, and drops to the Canvas effect when Metal cannot draw.
struct OverlayShaderLayer: View {
    let kind: OverlayShaderKind
    let theme: OverlayTheme
    var quality: OverlayArtworkQuality = .full
    var animate: Bool = true
    var urgency: OverlayUrgency? = nil
    var now: Date? = nil
    var forceFallback = false

    @State private var degraded = false
    @Environment(\.meetingNowFrozenNow) private var environmentFrozenNow
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var frozenNow: Date? { now ?? environmentFrozenNow }
    private var pipelineAvailable: Bool { !forceFallback && OverlayShaderPipelines.pipeline != nil }

    var body: some View {
        let choice = OverlayShaderRendererChoice.choice(
            kind: kind,
            quality: quality,
            pipelineAvailable: pipelineAvailable,
            animate: animate,
            reduceMotion: reduceMotion,
            frozenNow: frozenNow
        )
        Group {
            switch choice {
            case .metal:
                if degraded {
                    fallback
                } else {
                    OverlayMetalShaderView(
                        kind: kind,
                        theme: theme,
                        urgency: urgency,
                        quality: quality,
                        followPointer: theme.style.parallax,
                        onNeedsFallback: { degraded = true }
                    )
                }
            case .stillFrame:
                GeometryReader { geometry in
                    if let frozen = frozenNow,
                       let image = snapshot(at: frozen, size: geometry.size) {
                        Image(decorative: image, scale: 1)
                            .resizable()
                    } else {
                        fallback
                    }
                }
            case .canvasFallback:
                fallback
            }
        }
        .allowsHitTesting(false)
    }

    private var fallback: some View {
        OverlayAnimatedLayer(
            kind: kind.fallback,
            colors: OverlayEffectColors(theme: theme),
            animate: false,
            urgency: urgency,
            now: frozenNow
        )
    }

    private func snapshot(at date: Date, size: CGSize) -> CGImage? {
        let scale = CGFloat(TranscriberTheme.ArtworkTokens.shaderScaleFull)
        let width = max(1, Int(size.width * scale))
        let height = max(1, Int(size.height * scale))
        var frozen = OverlayShaderUniformsBuilder.make(kind: kind, theme: theme, urgency: urgency, at: date, size: size)
        frozen.res = SIMD2(Float(width), Float(height))
        return OverlayShaderPipelines.snapshot(frozen, width: width, height: height)
    }
}

/// Builds the uniforms a shader frame draws with from a kind, theme, urgency clock and moment.
enum OverlayShaderUniformsBuilder {
    static func make(kind: OverlayShaderKind, theme: OverlayTheme, urgency: OverlayUrgency?,
                     at date: Date, size: CGSize) -> OverlayShaderUniforms {
        let palette = OverlayShaderPalette(theme: theme)
        let time = Float((date.timeIntervalSinceReferenceDate + (urgency?.extraTime(at: date) ?? 0))
            .truncatingRemainder(dividingBy: 3600))
        let level = Float(urgency?.level(at: date) ?? 0)
        let pad = Float(urgency?.sinceStart(date) ?? -1)
        return OverlayShaderUniforms(
            c1: palette.c1,
            c2: palette.c2,
            accent: palette.accent,
            res: SIMD2(Float(size.width), Float(size.height)),
            mouse: SIMD2(0.5, 0.5),
            time: time,
            urgency: level,
            kind: kind.rawValue,
            pad: pad,
            light: palette.light
        )
    }
}

/// The live Metal shader wrapped in an MTKView. It draws at the scale the controller allows and
/// reports slow frames back so a base machine settles instead of dropping frames.
private struct OverlayMetalShaderView: NSViewRepresentable {
    let kind: OverlayShaderKind
    let theme: OverlayTheme
    let urgency: OverlayUrgency?
    let quality: OverlayArtworkQuality
    let followPointer: Bool
    let onNeedsFallback: () -> Void

    final class Coordinator: NSObject, MTKViewDelegate {
        var parent: OverlayMetalShaderView
        private var scaleController: OverlayShaderScaleController
        private var smoothedMouse = SIMD2<Float>(0.5, 0.5)
        private var reportedFallback = false

        init(_ parent: OverlayMetalShaderView) {
            self.parent = parent
            let ceiling = min(parent.kind.resolutionCeiling, parent.quality.shaderScaleCeiling)
            self.scaleController = OverlayShaderScaleController(ceiling: ceiling)
        }

        func update(_ parent: OverlayMetalShaderView) {
            self.parent = parent
            let ceiling = min(parent.kind.resolutionCeiling, parent.quality.shaderScaleCeiling)
            scaleController.setCeiling(ceiling)
        }

        func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}

        func draw(in view: MTKView) {
            guard let pipeline = OverlayShaderPipelines.pipeline,
                  let queue = OverlayShaderPipelines.commandQueue,
                  view.bounds.width > 0, view.bounds.height > 0 else { return }
            let backing = view.window?.backingScaleFactor ?? NSScreen.main?.backingScaleFactor ?? 2
            let scale = scaleController.scale
            let size = CGSize(width: max(1, (view.bounds.width * backing * scale).rounded()),
                              height: max(1, (view.bounds.height * backing * scale).rounded()))
            if view.drawableSize != size {
                view.drawableSize = size
            }
            guard let pass = view.currentRenderPassDescriptor,
                  let drawable = view.currentDrawable,
                  let command = queue.makeCommandBuffer(),
                  let encoder = command.makeRenderCommandEncoder(descriptor: pass) else { return }
            let now = Date()
            var uniforms = OverlayShaderUniformsBuilder.make(
                kind: parent.kind,
                theme: parent.theme,
                urgency: parent.urgency,
                at: now,
                size: size
            )
            uniforms.light = OverlayShaderPalette(theme: parent.theme).light
            uniforms.res = SIMD2(Float(drawable.texture.width), Float(drawable.texture.height))
            uniforms.mouse = parent.followPointer ? mouse(in: view) : SIMD2(0.5, 0.5)
            encoder.setRenderPipelineState(pipeline)
            encoder.setFragmentBytes(&uniforms, length: MemoryLayout<OverlayShaderUniforms>.stride, index: 0)
            encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
            encoder.endEncoding()
            command.addCompletedHandler { [weak self] buffer in
                let gpuMs = (buffer.gpuEndTime - buffer.gpuStartTime) * 1000
                guard gpuMs > 0 else { return }
                DispatchQueue.main.async {
                    guard let self else { return }
                    let changed = self.scaleController.update(frameTimeMilliseconds: gpuMs, now: CACurrentMediaTime())
                    if changed, self.scaleController.wantsStaticFallback, !self.reportedFallback {
                        self.reportedFallback = true
                        self.parent.onNeedsFallback()
                    }
                }
            }
            command.present(drawable)
            command.commit()
        }

        private func mouse(in view: MTKView) -> SIMD2<Float> {
            guard let window = view.window else { return smoothedMouse }
            let location = view.convert(window.mouseLocationOutsideOfEventStream, from: nil)
            let width = max(view.bounds.width, 1)
            let height = max(view.bounds.height, 1)
            let target = SIMD2(Float(min(max(location.x / width, 0), 1)),
                               Float(1 - min(max(location.y / height, 0), 1)))
            smoothedMouse += (target - smoothedMouse) * 0.08
            return smoothedMouse
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeNSView(context: Context) -> MTKView {
        let view = MTKView(frame: .zero, device: OverlayShaderPipelines.device)
        view.colorPixelFormat = .bgra8Unorm
        view.framebufferOnly = true
        view.enableSetNeedsDisplay = false
        view.isPaused = false
        view.autoResizeDrawable = false
        view.delegate = context.coordinator
        return view
    }

    func updateNSView(_ nsView: MTKView, context: Context) {
        context.coordinator.update(self)
    }

    static func dismantleNSView(_ nsView: MTKView, coordinator: Coordinator) {
        nsView.delegate = nil
        nsView.isPaused = true
    }
}


