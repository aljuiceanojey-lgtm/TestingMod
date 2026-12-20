package com.monoglow;

import net.minecraft.client.gui.GuiGraphics;

import net.minecraft.client.gui.components.Button;

import net.minecraft.client.gui.screens.Screen;

import net.minecraft.network.chat.Component;

public class MonoGlowScreen extends Screen {

    private int centerX;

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
        int width,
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
                width,
                buttonHeight

            ).build()
        );
    }

    @Override
    protected void init() {

        centerX = width / 2;

        MonoGlowConfig c =
            MonoGlowConfig.INSTANCE;

        int left = centerX - 120;

        int right = centerX + 2;

        buttonHeight =
            height < 230 ? 16 : 20;

        rowHeight = buttonHeight + 3;

        int totalHeight =
            rowHeight * 8 + 36;

        startY =
            (height - totalHeight) / 2 + 36;

        // ROW 1

        addSetting(
            left,
            startY,
            118,
            "Outline: " + status(c.enabled),

            () -> c.enabled = !c.enabled
        );

        addSetting(
            right,
            startY,
            118,
            "Soft Glow: " + status(c.softGlow),

            () -> c.softGlow = !c.softGlow
        );

        // ROW 2

        addSetting(
            left,
            startY + rowHeight,
            118,
            "Hide Hands: " + status(c.hideHands),

            () -> c.hideHands = !c.hideHands
        );

        addSetting(
            right,
            startY + rowHeight,
            118,
            "Empty Hand: "
                + status(c.showEmptyHand),

            () -> c.showEmptyHand =
                !c.showEmptyHand
        );

        // ROW 3

        addSetting(
            left,
            startY + rowHeight * 2,
            118,
            "Main Hand: " + status(c.mainHand),

            () -> c.mainHand = !c.mainHand
        );

        addSetting(
            right,
            startY + rowHeight * 2,
            118,
            "Offhand: " + status(c.offHand),

            () -> c.offHand = !c.offHand
        );

        // ROW 4

        addSetting(
            left,
            startY + rowHeight * 3,
            240,
            "<   " + c.getAnimationName() + "   >",

            c::nextAnimation
        );

        // ROW 5

        addSetting(
            left,
            startY + rowHeight * 4,
            118,
            "Thickness: " + c.thickness + "px",

            () -> c.thickness =
                c.thickness % 6 + 1
        );

        addSetting(
            right,
            startY + rowHeight * 4,
            118,
            "Speed: " + c.speed + "%",

            () -> c.speed =
                (c.speed + 10) % 110
        );

        // ROW 6

        addSetting(
            left,
            startY + rowHeight * 5,
            118,
            "Glow: " + c.glowIntensity + "%",

            () -> c.glowIntensity =
                (c.glowIntensity + 5) % 105
        );

        addSetting(
            right,
            startY + rowHeight * 5,
            118,
            "Clouds: " + status(c.stormClouds),

            () -> c.stormClouds =
                !c.stormClouds
        );

        // ROW 7 - WORLD EFFECTS

        addSetting(
            left,
            startY + rowHeight * 6,
            118,
            "Night Vision: "
                + status(c.nightVision),

            () -> c.nightVision =
                !c.nightVision
        );

        addSetting(
            right,
            startY + rowHeight * 6,
            118,
            "Lightning: "
                + status(c.cloudLightning),

            () -> c.cloudLightning =
                !c.cloudLightning
        );

        // ROW 8

        addSetting(
            left,
            startY + rowHeight * 7,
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
                startY + rowHeight * 7,
                118,
                buttonHeight

            ).build()
        );
    }

    private void drawPreview(
        GuiGraphics graphics
    ) {

        MonoGlowConfig c =
            MonoGlowConfig.INSTANCE;

        if (!c.enabled) {

            return;
        }

        int x = centerX - 120;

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
                    x + i,
                    y - 2,
                    x + i + 2,
                    y + 4,
                    glow
                );
            }

            graphics.fill(
                x + i,
                y,
                x + i + 2,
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
            "GREY SUPERSTORM",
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
