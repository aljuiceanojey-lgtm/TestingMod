package com.monoglow;

import net.minecraft.client.gui.GuiGraphics;

import net.minecraft.client.gui.components.Button;

import net.minecraft.client.gui.screens.Screen;

import net.minecraft.network.chat.Component;

public class MonoGlowScreen extends Screen {

    private int centerX;
    private int centerY;

    private int startY;
    private int rowHeight;
    private int buttonHeight;

    public MonoGlowScreen() {

        super(
            Component.literal("MonoGlow")
        );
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

            ).bounds(

                x,
                y,
                w,
                buttonHeight

            ).build()
        );
    }

    @Override
    protected void init() {

        centerX = width / 2;
        centerY = height / 2;

        MonoGlowConfig c =
            MonoGlowConfig.INSTANCE;

        int left = centerX - 120;

        int right = centerX + 2;

        buttonHeight =
            height < 230 ? 16 : 20;

        rowHeight = buttonHeight + 3;

        int totalHeight =
            rowHeight * 7 + 36;

        startY =
            (height - totalHeight) / 2 + 36;

        int y = startY;

        // =================================
        // ROW 1 - ITEM OUTLINE
        // =================================

        addSetting(
            left,
            y,
            118,
            "Outline: " + status(c.enabled),

            () -> c.enabled = !c.enabled
        );

        addSetting(
            right,
            y,
            118,
            "Soft Glow: " + status(c.softGlow),

            () -> c.softGlow = !c.softGlow
        );

        // =================================
        // ROW 2 - HAND VISIBILITY
        // =================================

        addSetting(
            left,
            y + rowHeight,
            118,
            "Hide Hands: " + status(c.hideHands),

            () -> c.hideHands = !c.hideHands
        );

        addSetting(
            right,
            y + rowHeight,
            118,
            "Empty Hand: "
                + status(c.showEmptyHand),

            () -> c.showEmptyHand =
                !c.showEmptyHand
        );

        // =================================
        // ROW 3 - HAND SELECTION
        // =================================

        addSetting(
            left,
            y + rowHeight * 2,
            118,
            "Main Hand: " + status(c.mainHand),

            () -> c.mainHand = !c.mainHand
        );

        addSetting(
            right,
            y + rowHeight * 2,
            118,
            "Offhand: " + status(c.offHand),

            () -> c.offHand = !c.offHand
        );

        // =================================
        // ROW 4 - ANIMATION
        // =================================

        addSetting(
            left,
            y + rowHeight * 3,
            240,
            "<   " + c.getAnimationName() + "   >",

            c::nextAnimation
        );

        // =================================
        // ROW 5 - THICKNESS AND SPEED
        // =================================

        addSetting(
            left,
            y + rowHeight * 4,
            118,
            "Thickness: " + c.thickness + "px",

            () -> c.thickness =
                c.thickness % 6 + 1
        );

        addSetting(
            right,
            y + rowHeight * 4,
            118,
            "Speed: " + c.speed + "%",

            () -> c.speed =
                (c.speed + 10) % 110
        );

        // =================================
        // ROW 6 - GLOW AND CLOUDS
        // =================================

        addSetting(
            left,
            y + rowHeight * 5,
            118,
            "Glow: " + c.glowIntensity + "%",

            () -> c.glowIntensity =
                (c.glowIntensity + 5) % 105
        );

        addSetting(
            right,
            y + rowHeight * 5,
            118,
            "Clouds: " + status(c.stormClouds),

            () -> c.stormClouds =
                !c.stormClouds
        );

        // =================================
        // ROW 7 - RESET AND SAVE
        // =================================

        addSetting(
            left,
            y + rowHeight * 6,
            118,
            "Reset",

            MonoGlowConfig::reset
        );

        addRenderableWidget(

            Button.builder(

                Component.literal(
                    "Save & Close"
                ),

                button -> onClose()

            ).bounds(

                right,
                y + rowHeight * 6,
                118,
                buttonHeight

            ).build()
        );
    }

    // =====================================
    // MONOCHROME ANIMATION PREVIEW
    // =====================================

    private void drawPreview(
        GuiGraphics graphics
    ) {

        MonoGlowConfig c =
            MonoGlowConfig.INSTANCE;

        if (!c.enabled) {
            return;
        }

        int startX = centerX - 120;

        int y = startY - 10;

        for (int i = 0; i < 240; i += 2) {

            float position = i / 240.0f;

            int color =
                MonoGlowAnimation.getColor(
                    position
                );

            if (c.softGlow) {

                int glow =
                    MonoGlowAnimation.getGlowColor(
                        position
                    );

                graphics.fill(
                    startX + i,
                    y - 2,
                    startX + i + 2,
                    y + 4,
                    glow
                );
            }

            graphics.fill(
                startX + i,
                y,
                startX + i + 2,
                y + 2,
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

        super.render(
            graphics,
            mouseX,
            mouseY,
            delta
        );

        graphics.drawCenteredString(
            font,
            "M O N O G L O W",
            centerX,
            startY - 35,
            0xFFFFFFFF
        );

        graphics.drawCenteredString(
            font,
            "PREMIUM EDITION",
            centerX,
            startY - 23,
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
