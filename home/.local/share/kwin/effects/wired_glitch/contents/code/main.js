"use strict";
// wired_glitch: light glitch on open/close. Fade + a few tiny horizontal jumps + one flicker.
const skip = {
    "ksmserver ksmserver": true,
    "ksmserver-logout-greeter ksmserver-logout-greeter": true,
    "ksplashqml ksplashqml": true,
};

function isTarget(w) {
    if (skip[w.windowClass]) return false;
    if (w.windowClass == "spectacle org.kde.spectacle") return false;
    if (w.popupWindow || w.lockScreen || w.outline) return false;
    if (w.windowClass == "plasmashell plasmashell" || w.windowClass == "plasmashell org.kde.plasmashell") return w.hasDecoration;
    if (w.hasDecoration) return true;
    if (!w.managed) return false;
    return w.normalWindow || w.dialog;
}

function forceRoles(w, on) {
    w.setData(Effect.WindowForceBackgroundContrastRole, on ? true : null);
    w.setData(Effect.WindowForceBlurRole, on ? true : null);
}

const JITTER = [[-9, 0], [6, 1], [-3, 0], [2, 0]];   // px offsets, decay toward 0

function jitter(w, step, scale) {
    const anims = [];
    for (let i = 0; i < JITTER.length; i++) {
        anims.push(animate({
            window: w, duration: step, delay: i * step,
            animations: [{ type: Effect.Translation,
                           from: { value1: JITTER[i][0] * scale, value2: JITTER[i][1] * scale },
                           to: { value1: 0, value2: 0 } }]
        }));
    }
    return anims;
}

class WiredGlitch {
    constructor() {
        effect.configChanged.connect(this.load.bind(this));
        effect.animationEnded.connect((w) => forceRoles(w, false));
        effects.windowAdded.connect(this.added.bind(this));
        effects.windowClosed.connect(this.closed.bind(this));
        this.load();
    }
    load() {
        this.dur = animationTime(effect.readConfig("Duration", 240));
        this.step = Math.max(20, Math.round(this.dur / 6));
    }
    added(w) {
        if (effects.hasActiveFullScreenEffect || !isTarget(w) || !w.visible) return;
        if (effect.isGrabbed(w, Effect.WindowAddedGrabRole)) return;
        forceRoles(w, true);
        w.wiredIn = [animate({
            window: w, curve: QEasingCurve.OutCubic, duration: this.dur,
            animations: [{ type: Effect.Opacity, from: 0, to: 1 }]
        })].concat(jitter(w, this.step, 1));
        // single flicker near the end
        w.wiredIn.push(animate({
            window: w, duration: this.step, delay: Math.round(this.dur * 0.6),
            animations: [{ type: Effect.Opacity, from: 0.55, to: 1 }]
        }));
    }
    closed(w) {
        if (effects.hasActiveFullScreenEffect || !isTarget(w) || !w.visible || w.skipsCloseAnimation) return;
        if (effect.isGrabbed(w, Effect.WindowClosedGrabRole)) return;
        if (w.wiredIn) { w.wiredIn.forEach(a => cancel(a)); delete w.wiredIn; }
        forceRoles(w, true);
        w.wiredOut = animate({
            window: w, curve: QEasingCurve.InCubic, duration: Math.round(this.dur * 0.8),
            animations: [
                { type: Effect.Opacity, to: 0 },
                { type: Effect.Translation, to: { value1: 7, value2: 0 } }
            ]
        });
    }
}
new WiredGlitch();
