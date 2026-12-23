// wired-crt: líneas de escaneo suaves + viñeta + brillo rosa en texto claro.
// Sutil a propósito para no cansar la vista. Para desactivarlo, comentá
// la línea custom-shader en config.ghostty.
void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec2 uv = fragCoord / iResolution.xy;
    vec4 c = texture(iChannel0, uv);

    // líneas de escaneo: cada 3 px una franja apenas más oscura
    float scan = 0.94 + 0.06 * step(1.0, mod(fragCoord.y, 3.0));

    // viñeta suave en los bordes
    vec2 d = uv - 0.5;
    float vig = 1.0 - dot(d, d) * 0.30;

    // brillo rosa leve en los píxeles claros (texto)
    float lum = dot(c.rgb, vec3(0.3, 0.55, 0.15));
    vec3 glow = vec3(0.96, 0.66, 0.78) * smoothstep(0.55, 1.0, lum) * 0.05;

    fragColor = vec4(c.rgb * scan * vig + glow, c.a);
}
