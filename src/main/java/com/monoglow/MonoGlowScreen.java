package com.monoglow;

import net.minecraft.client.gui.GuiGraphics;
import net.minecraft.client.gui.components.Button;
import net.minecraft.client.gui.screens.Screen;

import net.minecraft.network.chat.Component;

public class MonoGlowScreen extends Screen {

    private int centerX;
    private int centerY;

    public MonoGlowScreen() {
        super(Component.literal("MonoGlow"));
    }

    private String status(boolean value) {

        return value ? "ON" : "OFF";
    }

    private void addSetting(
            int x,
            int y,
            int w,
            String label,
            Runnable action
    ) {

        addRenderableWidget(
                Button.builder(
                        Component.literal(label),
                        button -> {

                            action.run();

                            MonoGlowConfig.save();

                            rebuildWidgets();
                        }
                ).bounds(x, y, w, 20).build()
        );
    }

    @Override
    protected void init() {

        centerX = width / 2;
        centerY = height / 2;

        MonoGlowConfig c = MonoGlowConfig.INSTANCE;

        int left = centerX - 120;
        int right = centerX + 2;

        int y = centerY - 60;

        addSetting(
                left, y, 118,
                "Outline: " + status(c.enabled),
                () -> c.enabled = !c.enabled
        );

        addSetting(
                right, y, 118,
                "Glow: " + status(c.softGlow),
                () -> c.softGlow = !c.softGlow
        );

        addSetting(
                left, y + 23, 118,
                "Hide Hands: " + status(c.hideHands),
                () -> c.hideHands = !c.hideHands
        );

        addSetting(
                right, y + 23, 118,
                "Empty Hand: " + status(c.showEmptyHand),
                () -> c.showEmptyHand = !c.showEmptyHand
        );

        addSetting(
                left, y + 46, 118,
                "Main Hand: " + status(c.mainHand),
                () -> c.mainHand = !c.mainHand
        );

        addSetting(
                right, y + 46, 118,
                "Offhand: " + status(c.offHand),
                () -> c.offHand = !c.offHand
        );

        addSetting(
                left, y + 69, 240,
                "<   " + c.getAnimationName() + "   >",
                c::nextAnimation
        );

        addSetting(
                left, y + 92, 118,
                "Thickness: " + c.thickness + "px",
                () -> c.thickness = c.thickness % 6 + 1
        );

        addSetting(
                right, y + 92, 118,
                "Speed: " + c.speed + "%",
                () -> c.speed = (c.speed + 10) % 110
        );

        addSetting(
                left, y + 115, 118,
                "Glow: " + c.glowIntensity + "%",
                () -> c.glowIntensity =
                        (c.glowIntensity + 5) % 105
        );

        addSetting(
                right, y + 115, 118,
                "Reset",
                MonoGlowConfig::reset
        );

        addRenderableWidget(
                Button.builder(
                        Component.literal("Save & Close"),
                        button -> onClose()
                ).bounds(
                        left,
                        y + 138,
                        240,
                        20
                ).build()
        );
    }

    private void drawPreview(GuiGraphics graphics) {

        MonoGlowConfig c = MonoGlowConfig.INSTANCE;

        int startX = centerX - 120;
        int y = centerY - 71;

        if (!c.enabled) {
            return;
        }

        for (int i = 0; i < 240; i++) {

            float position = i / 240.0f;

            int color =
                    MonoGlowAnimation.getColor(position);

            int glow =
                    MonoGlowAnimation.getGlowColor(position);

            if (c.softGlow) {

                graphics.fill(
                        startX + i,
                        y - 2,
                        startX + i + 1,
                        y + c.thickness + 2,
                        glow
                );
            }

            graphics.fill(
                    startX + i,
                    y,
                    startX + i + 1,
                    y + c.thickness,
                    color
            );
        }
    }

    @Override
    public void render(
            GuiGraphics graphics,
            int mouseX,
            int mouseY,
            float delta
    ) {

        super.render(graphics, mouseX, mouseY, delta);

        graphics.drawCenteredString(
                font,
                "M O N O G L O W",
                centerX,
                centerY - 100,
                0xFFFFFFFF
        );

        graphics.drawCenteredString(
                font,
                "PREMIUM  /  v1.1.0",
                centerX,
                centerY - 87,
                0xFFAAAAAA
        );

        drawPreview(graphics);
    }

    @Override
    public void onClose() {

        MonoGlowConfig.save();

        super.onClose();
    }

    @Override
    public boolean isPauseScreen() {

        return false;
    }
}
