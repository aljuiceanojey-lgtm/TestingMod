package com.monoglow;

import com.mojang.brigadier.arguments.IntegerArgumentType;

import net.fabricmc.fabric.api.client.command.v2.ClientCommandManager;
import net.fabricmc.fabric.api.client.command.v2.ClientCommandRegistrationCallback;

import net.minecraft.network.chat.Component;

public final class StormCloudCommands {

    private StormCloudCommands() {
    }

    public static void register() {

        ClientCommandRegistrationCallback.EVENT.register(
            (dispatcher, registryAccess) -> {

                var root = ClientCommandManager.literal("stormclouds");

                // Toggle storm clouds

                root.executes(context -> {

                    MonoGlowConfig c = MonoGlowConfig.INSTANCE;

                    c.stormClouds = !c.stormClouds;

                    MonoGlowConfig.save();

                    String state = c.stormClouds
                            ? "ON"
                            : "OFF";

                    context.getSource().sendFeedback(
                        Component.literal(
                            "Storm Clouds: " + state
                        )
                    );

                    return 1;
                });

                // Toggle lightning

                root.then(
                    ClientCommandManager.literal("lightning")
                        .executes(context -> {

                            MonoGlowConfig c = MonoGlowConfig.INSTANCE;

                            c.cloudLightning = !c.cloudLightning;

                            MonoGlowConfig.save();

                            String state = c.cloudLightning
                                    ? "ON"
                                    : "OFF";

                            context.getSource().sendFeedback(
                                Component.literal(
                                    "Cloud Lightning: " + state
                                )
                            );

                            return 1;
                        })
                );

                // Cloud quality

                root.then(
                    ClientCommandManager.literal("quality")
                        .then(
                            ClientCommandManager.argument(
                                "value",
                                IntegerArgumentType.integer(0, 2)
                            ).executes(context -> {

                                int value =
                                    IntegerArgumentType.getInteger(
                                        context,
                                        "value"
                                    );

                                MonoGlowConfig.INSTANCE.cloudQuality = value;

                                MonoGlowConfig.save();

                                String quality = switch (value) {

                                    case 0 -> "Performance";

                                    case 1 -> "Balanced";

                                    default -> "High";
                                };

                                context.getSource().sendFeedback(
                                    Component.literal(
                                        "Cloud Quality: " + quality
                                    )
                                );

                                return 1;
                            })
                        )
                );

                // Cloud density

                root.then(
                    ClientCommandManager.literal("density")
                        .then(
                            ClientCommandManager.argument(
                                "value",
                                IntegerArgumentType.integer(0, 100)
                            ).executes(context -> {

                                int value =
                                    IntegerArgumentType.getInteger(
                                        context,
                                        "value"
                                    );

                                MonoGlowConfig.INSTANCE.cloudDensity = value;

                                MonoGlowConfig.save();

                                context.getSource().sendFeedback(
                                    Component.literal(
                                        "Cloud Density: " + value + "%"
                                    )
                                );

                                return 1;
                            })
                        )
                );

                // Cloud movement speed

                root.then(
                    ClientCommandManager.literal("speed")
                        .then(
                            ClientCommandManager.argument(
                                "value",
                                IntegerArgumentType.integer(0, 100)
                            ).executes(context -> {

                                int value =
                                    IntegerArgumentType.getInteger(
                                        context,
                                        "value"
                                    );

                                MonoGlowConfig.INSTANCE.cloudSpeed = value;

                                MonoGlowConfig.save();

                                context.getSource().sendFeedback(
                                    Component.literal(
                                        "Cloud Speed: " + value + "%"
                                    )
                                );

                                return 1;
                            })
                        )
                );

                // Show current settings

                root.then(
                    ClientCommandManager.literal("status")
                        .executes(context -> {

                            MonoGlowConfig c = MonoGlowConfig.INSTANCE;

                            String quality = switch (c.cloudQuality) {

                                case 0 -> "Performance";

                                case 1 -> "Balanced";

                                default -> "High";
                            };

                            String message =
                                "=== STORM CLOUDS ===\n"
                                + "Clouds: "
                                + (c.stormClouds ? "ON" : "OFF")
                                + "\nLightning: "
                                + (c.cloudLightning ? "ON" : "OFF")
                                + "\nDensity: "
                                + c.cloudDensity + "%"
                                + "\nSpeed: "
                                + c.cloudSpeed + "%"
                                + "\nQuality: "
                                + quality;

                            context.getSource().sendFeedback(
                                Component.literal(message)
                            );

                            return 1;
                        })
                );

                // Reset cloud settings only

                root.then(
                    ClientCommandManager.literal("reset")
                        .executes(context -> {

                            MonoGlowConfig c = MonoGlowConfig.INSTANCE;

                            c.stormClouds = true;

                            c.cloudLightning = true;

                            c.cloudDensity = 85;

                            c.cloudSpeed = 35;

                            c.cloudQuality = 1;

                            MonoGlowConfig.save();

                            context.getSource().sendFeedback(
                                Component.literal(
                                    "Storm Clouds settings reset successfully."
                                )
                            );

                            return 1;
                        })
                );

                dispatcher.register(root);
            }
        );
    }
}
