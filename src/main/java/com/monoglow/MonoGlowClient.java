package com.monoglow;

import com.mojang.blaze3d.platform.InputConstants;

import net.fabricmc.api.ClientModInitializer;

import net.fabricmc.fabric.api.client.command.v2.ClientCommandManager;
import net.fabricmc.fabric.api.client.command.v2.ClientCommandRegistrationCallback;
import net.fabricmc.fabric.api.client.event.lifecycle.v1.ClientTickEvents;
import net.fabricmc.fabric.api.client.keybinding.v1.KeyBindingHelper;

import net.minecraft.client.KeyMapping;
import net.minecraft.client.Minecraft;

import net.minecraft.network.chat.Component;

import org.lwjgl.glfw.GLFW;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

public class MonoGlowClient implements ClientModInitializer {

    public static final String MOD_ID =
            "monoglow";

    public static final Logger LOGGER =
            LoggerFactory.getLogger(
                    "MonoGlow"
            );

    public static KeyMapping OPEN_SETTINGS;

    private static boolean firstJoin = true;

    private static boolean openRequested = false;

    private static int joinTicks = 0;

    @Override
    public void onInitializeClient() {

        LOGGER.info(
                "================================"
        );

        LOGGER.info(
                "MonoGlow CLIENT STARTED"
        );

        LOGGER.info(
                "Storm Clouds Edition"
        );

        LOGGER.info(
                "================================"
        );

        MonoGlowConfig.load();

        registerKeybind();

        registerCommands();

        StormCloudCommands.register();

        ClientTickEvents.END_CLIENT_TICK.register(
                MonoGlowClient::onClientTick
        );

        LOGGER.info(
                "MonoGlow initialization complete."
        );
    }

    // =====================================
    // KEYBIND
    // =====================================

    private void registerKeybind() {

        OPEN_SETTINGS =
                KeyBindingHelper.registerKeyBinding(

                        new KeyMapping(

                                "key.monoglow.settings",

                                InputConstants.Type.KEYSYM,

                                GLFW.GLFW_KEY_C,

                                KeyMapping.Category.MISC
                        )
                );

        LOGGER.info(
                "MonoGlow C keybind registered."
        );
    }

    // =====================================
    // MONOGLOW COMMANDS
    // =====================================

    private void registerCommands() {

        ClientCommandRegistrationCallback.EVENT.register(
                (dispatcher, registryAccess) -> {

                    dispatcher.register(

                            ClientCommandManager
                                    .literal("monoglow")

                                    .executes(context -> {

                                        openRequested = true;

                                        return 1;
                                    })

                                    .then(
                                            ClientCommandManager
                                                    .literal("reset")

                                                    .executes(context -> {

                                                        MonoGlowConfig.reset();

                                                        context.getSource()
                                                                .sendFeedback(
                                                                        Component.literal(
                                                                                "§f§lMONOGLOW §8» §7Settings reset."
                                                                        )
                                                                );

                                                        return 1;
                                                    })
                                    )

                                    .then(
                                            ClientCommandManager
                                                    .literal("status")

                                                    .executes(context -> {

                                                        context.getSource()
                                                                .sendFeedback(
                                                                        Component.literal(
                                                                                "§f§lMONOGLOW §8» §aLoaded"
                                                                        )
                                                                );

                                                        return 1;
                                                    })
                                    )
                    );
                }
        );
    }

    // =====================================
    // CLIENT TICK
    // =====================================

    private static void onClientTick(
            Minecraft client
    ) {

        if (client.player == null ||
                client.level == null) {

            joinTicks = 0;

            return;
        }

        while (OPEN_SETTINGS.consumeClick()) {

            if (client.screen == null) {

                openRequested = true;
            }
        }

        // =================================
        // FIRST WORLD JOIN
        // =================================

        if (firstJoin &&
                client.screen == null) {

            joinTicks++;

            if (joinTicks >= 60) {

                firstJoin = false;

                client.gui.getChat().addMessage(
                        Component.literal(
                                "§f§lMONOGLOW §8» §aLoaded successfully!"
                        )
                );

                client.gui.getChat().addMessage(
                        Component.literal(
                                "§7Press §fC §7or type §f/monoglow"
                        )
                );

                client.gui.getChat().addMessage(
                        Component.literal(
                                "§7Cloud settings: §f/stormclouds status"
                        )
                );

                openRequested = true;

                LOGGER.info(
                        "MonoGlow first world join detected."
                );
            }
        }

        // =================================
        // OPEN SETTINGS
        // =================================

        if (openRequested &&
                client.screen == null) {

            openRequested = false;

            client.setScreen(
                    new MonoGlowScreen()
            );
        }
    }
}
