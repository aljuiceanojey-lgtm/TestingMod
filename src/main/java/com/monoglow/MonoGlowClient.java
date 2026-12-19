package com.monoglow;

import com.mojang.blaze3d.platform.InputConstants;

import net.fabricmc.api.ClientModInitializer;

import net.fabricmc.fabric.api.client.event.lifecycle.v1.ClientTickEvents;
import net.fabricmc.fabric.api.client.keybinding.v1.KeyBindingHelper;

import net.minecraft.client.KeyMapping;

import org.lwjgl.glfw.GLFW;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

public class MonoGlowClient implements ClientModInitializer {

    public static final String MOD_ID = "monoglow";

    public static final Logger LOGGER =
            LoggerFactory.getLogger("MonoGlow");

    public static KeyMapping OPEN_SETTINGS;

    @Override
    public void onInitializeClient() {

        LOGGER.info("Initializing MonoGlow...");

        MonoGlowConfig.load();

        OPEN_SETTINGS = KeyBindingHelper.registerKeyBinding(
                new KeyMapping(
                        "key.monoglow.settings",
                        InputConstants.Type.KEYSYM,
                        GLFW.GLFW_KEY_C,
                        KeyMapping.Category.MISC
                )
        );

        ClientTickEvents.END_CLIENT_TICK.register(client -> {

            while (OPEN_SETTINGS.consumeClick()) {

                if (client.player != null && client.screen == null) {
                    client.setScreen(new MonoGlowScreen());
                }
            }
        });

        LOGGER.info("MonoGlow initialized.");
    }
}
