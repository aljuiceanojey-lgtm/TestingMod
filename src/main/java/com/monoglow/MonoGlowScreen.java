package com.monoglow;

import net.minecraft.client.gui.GuiGraphics;
import net.minecraft.client.gui.components.Button;
import net.minecraft.client.gui.screens.Screen;

import net.minecraft.network.chat.Component;

public class MonoGlowScreen extends Screen {

    public MonoGlowScreen() {
        super(Component.literal("MonoGlow"));
    }

    private String status(boolean value) {
        return value ? "ON" : "OFF";
    }

    @Override
    protected void init() {

        MonoGlowConfig config = MonoGlowConfig.INSTANCE;

        int x = width / 2 - 100;
        int y = height / 2 - 65;

        addRenderableWidget(
                Button.builder(
                        Component.literal(
                                "Item Outline: " + status(config.enabled)
                        ),
                        button -> {

                            config.enabled = !config.enabled;

                            button.setMessage(Component.literal(
                                    "Item Outline: " + status(config.enabled)
                            ));

                            MonoGlowConfig.save();
                        }
                ).bounds(x, y, 200, 20).build()
        );

        addRenderableWidget(
                Button.builder(
                        Component.literal(
                                "Hide Hands: " + status(config.hideHands)
                        ),
                        button -> {

                            config.hideHands = !config.hideHands;

                            button.setMessage(Component.literal(
                                    "Hide Hands: " + status(config.hideHands)
                            ));

                            MonoGlowConfig.save();
                        }
                ).bounds(x, y + 23, 200, 20).build()
        );

        addRenderableWidget(
                Button.builder(
                        Component.literal(
                                "Show Empty Hand: "
                                        + status(config.showEmptyHand)
                        ),
                        button -> {

                            config.showEmptyHand =
                                    !config.showEmptyHand;

                            button.setMessage(Component.literal(
                                    "Show Empty Hand: "
                                            + status(config.showEmptyHand)
                            ));

                            MonoGlowConfig.save();
                        }
                ).bounds(x, y + 46, 200, 20).build()
        );

        addRenderableWidget(
                Button.builder(
                        Component.literal(
                                "Animation: " + config.getAnimationName()
                        ),
                        button -> {

                            config.nextAnimation();

                            button.setMessage(Component.literal(
                                    "Animation: "
                                            + config.getAnimationName()
                            ));

                            MonoGlowConfig.save();
                        }
                ).bounds(x, y + 69, 200, 20).build()
        );

        addRenderableWidget(
                Button.builder(
                        Component.literal(
                                "Soft Glow: " + status(config.softGlow)
                        ),
                        button -> {

                            config.softGlow = !config.softGlow;

                            button.setMessage(Component.literal(
                                    "Soft Glow: " + status(config.softGlow)
                            ));

                            MonoGlowConfig.save();
                        }
                ).bounds(x, y + 92, 200, 20).build()
        );

        addRenderableWidget(
                Button.builder(
                        Component.literal("Done"),
                        button -> onClose()
                ).bounds(x, y + 119, 200, 20).build()
        );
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
                "MONOGLOW",
                width / 2,
                height / 2 - 88,
                0xFFFFFFFF
        );

        graphics.drawCenteredString(
                font,
                "P R E M I U M",
                width / 2,
                height / 2 - 77,
                0xFFAAAAAA
        );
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
