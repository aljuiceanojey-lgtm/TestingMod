package com.monoglow;

public final class MonoGlowAnimation {

    private MonoGlowAnimation() {
    }

    public static int getColor(float position) {

        MonoGlowConfig config = MonoGlowConfig.INSTANCE;

        double time =
                System.nanoTime() / 1_000_000_000.0;

        double speed = config.speed / 50.0;

        double t = time * speed;

        double value;

        switch (config.animationMode) {

            case 0 -> {

                value = 0.5 + 0.5 * Math.sin(
                        position * Math.PI * 2.0
                                - t * 2.5
                );
            }

            case 1 -> {

                value = 0.5 + 0.5 * Math.sin(
                        t * 2.0
                );
            }

            case 2 -> {

                double wave =
                        Math.sin(position * 38.0 + t * 9.0)
                        + Math.sin(position * 71.0 - t * 6.0)
                        + Math.sin(position * 23.0 + t * 13.0);

                value = Math.pow(
                        Math.abs(wave / 3.0),
                        0.55
                );
            }

            case 3 -> value = 1.0;

            case 4 -> value = 0.0;

            case 5 -> {

                value = 0.5 + 0.5 * Math.cos(
                        position * Math.PI * 2.0
                );
            }

            default -> value = 1.0;
        }

        int brightness = (int) Math.round(
                Math.max(0.0, Math.min(1.0, value)) * 255.0
        );

        return 0xFF000000
                | (brightness << 16)
                | (brightness << 8)
                | brightness;
    }

    public static int getGlowColor(float position) {

        MonoGlowConfig config = MonoGlowConfig.INSTANCE;

        if (!config.softGlow) {
            return 0;
        }

        int color = getColor(position);

        int alpha = (int) (
                config.glowIntensity / 100.0 * 180.0
        );

        return (alpha << 24) | (color & 0x00FFFFFF);
    }
}
