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

                    var root =
                            ClientCommandManager.literal(
                                    "stormclouds"
                            );

                    root.executes(context -> {

                        MonoGlowConfig config =
                                MonoGlowConfig.INSTANCE;

                        config.stormClouds =
                                !config.stormClouds;

                        MonoGlowConfig.save();

                        context.getSource().sendFeedback(
                                Component.literal(
                                        "Storm Clouds: "
                                                + (config.stormClouds
                                                ? "ON"
                                                : "OFF")
                                )
                        );

                        return 1;
                    });

                    root.then(
                            ClientCommandManager
                                    .literal("lightning")

                                    .executes(context -> {

                                        MonoGlowConfig config =
                                                MonoGlowConfig.INSTANCE;

                                        config.cloudLightning =
                                                !config.cloudLightning;

                                        MonoGlowConfig.save();

                                        context.getSource().sendFeedback(
                                                Component.literal(
                                                        "Lightning: "
                                                                + (config.cloudLightning
                                                                ? "ON"
                                                                : "OFF")
                                                )
                                        );

                                        return 1;
                                    })
                    );

                    root.then(
                            ClientCommandManager
                                    .literal("quality")

                                    .then(
                                            ClientCommandManager.argument(
                                                    "value",
                                                    IntegerArgumentType.integer(
                                                            0,
                                                            2
                                                    )
                                            )

                                            .executes(context -> {

                                                int quality =
                                                        IntegerArgumentType.getInteger(
                                                                context,
                                                                "value"
                                                        );

                                                MonoGlowConfig.INSTANCE.cloudQuality =
                                                        quality;

                                                MonoGlowConfig.save();

                                                String name = switch (quality) {

                                                    case 0 -> "Performance";

                                                    case 1 -> "Balanced";

                                                    default -> "High";
                                                };

                                                context.getSource().sendFeedback(
                                                        Component.literal(
                                                                "Cloud Quality: "
                                                                        + name
                                                        )
                                                );

                                                return 1;
                                            })
                                    )
                    );

                    root.then(
                            ClientCommandManager
                                    .literal("density")

                                    .then(
                                            ClientCommandManager.argument(
                                                    "value",
                                                    IntegerArgumentType.integer(
                                                            0,
                                                            100
                                                    )
                                            )

                                            .executes(context -> {

                                                int density =
                                                        IntegerArgumentType.getInteger(
                                                                context,
                                                                "value"
                                                        );

                                                MonoGlowConfig.INSTANCE.cloudDensity =
                                                        density;

                                                MonoGlowConfig.save();

                                                context.getSource().sendFeedback(
                                                        Component.literal(
                                                                "Cloud Density: "
                                                                        + density
                                                                        + "%"
                                                        )
                                                );

                                                return 1;
                                            })
                                    )
                    );

                    root.then(
                            ClientCommandManager
                                    .literal("speed")

                                    .then(
                                            ClientCommandManager.argument(
                                                    "value",
                                                    IntegerArgumentType.integer(
                                                            0,
                                                            100
                                                    )
                                            )

                                            .executes(context -> {

                                                int speed =
                                                        IntegerArgumentType.getInteger(
                                                                context,
                                                                "value"
                                                        );

                                                MonoGlowConfig.INSTANCE.cloudSpeed =
                                                        speed;

                                                MonoGlowConfig.save();

                                                context.getSource().sendFeedback(
                                                        Component.literal(
                                                                "Cloud Speed: "
                                                                        + speed
                                                                        + "%"
                                                        )
                                                );

                                                return 1;
                                            })
                                    )
                    );

                    root.then(
                            ClientCommandManager
                                    .literal("status")

                                    .executes(context -> {

                                        MonoGlowConfig config =
                                                MonoGlowConfig.INSTANCE;

                                        String message =
                                                "Storm Clouds Settings\n"
                                                + "Enabled: "
                                                + config.stormClouds
                                                + "\nLightning: "
                                                + config.cloudLightning
                                                + "\nDensity: "
                                                + config.cloudDensity
                                                + "%"
                                                + "\nSpeed: "
                                                + config.cloudSpeed
                                                + "%"
                                                + "\nQuality: "
                                                + config.cloudQuality;

                                        context.getSource().sendFeedback(
                                                Component.literal(
                                                        message
                                                )
                                        );

                                        return 1;
                                    })
                    );

                    root.then(
                            ClientCommandManager
                                    .literal("reset")

                                    .executes(context -> {

                                        MonoGlowConfig config =
                                                MonoGlowConfig.INSTANCE;

                                        config.stormClouds = true;

                                        config.cloudLightning = true;

                                        config.cloudDensity = 85;

                                        config.cloudSpeed = 35;

                                        config.cloudQuality = 1;

                                        MonoGlowConfig.save();

                                        context.getSource().sendFeedback(
                                                Component.literal(
                                                        "Storm Clouds settings reset."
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
                                                    .literal("status")

                                                    .executes(context -> {

                                                        MonoGlowConfig c =
                                                                MonoGlowConfig.INSTANCE;

                                                        feedback(
                                                                context.getSource(),
                                                                "Storm Clouds: "
                                                                        + status(c.stormClouds)
                                                        );

                                                        feedback(
                                                                context.getSource(),
                                                                "Lightning: "
                                                                        + status(c.cloudLightning)
                                                        );

                                                        feedback(
                                                                context.getSource(),
                                                                "Density: §f"
                                                                        + c.cloudDensity
                                                                        + "%"
                                                        );

                                                        feedback(
                                                                context.getSource(),
                                                                "Speed: §f"
                                                                        + c.cloudSpeed
                                                                        + "%"
                                                        );

                                                        return feedback(
                                                                context.getSource(),
                                                                "Quality: §f"
                                                                        + c.getCloudQualityName()
                                                        );
                                                    })
                                    )

                                    .then(
                                            ClientCommandManager
                                                    .literal("reset")

                                                    .executes(context -> {

                                                        MonoGlowConfig c =
                                                                MonoGlowConfig.INSTANCE;

                                                        c.stormClouds = true;

                                                        c.cloudLightning = true;

                                                        c.cloudDensity = 85;

                                                        c.cloudSpeed = 35;

                                                        c.cloudQuality = 1;

                                                        MonoGlowConfig.save();

                                                        return feedback(
                                                                context.getSource(),
                                                                "Cloud settings reset."
                                                        );
                                                    })
                                    )
                    );
                }
        );
    }
}
