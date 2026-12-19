package com.monoglow;

import com.mojang.brigadier.arguments.IntegerArgumentType;

import net.fabricmc.fabric.api.client.command.v2.ClientCommandManager;
import net.fabricmc.fabric.api.client.command.v2.ClientCommandRegistrationCallback;
import net.fabricmc.fabric.api.client.command.v2.FabricClientCommandSource;

import net.minecraft.network.chat.Component;

public final class StormCloudCommands {

    private StormCloudCommands() {
    }

    private static int feedback(
            FabricClientCommandSource source,
            String message
    ) {

        source.sendFeedback(
                Component.literal(
                        "§f§lMONOGLOW §8» §7"
                                + message
                )
        );

        return 1;
    }

    private static String status(
            boolean value
    ) {

        return value
                ? "§aON"
                : "§cOFF";
    }

    public static void register() {

        ClientCommandRegistrationCallback.EVENT.register(
                (dispatcher, registryAccess) -> {

                    dispatcher.register(

                            ClientCommandManager
                                    .literal("stormclouds")

                                    .executes(context -> {

                                        MonoGlowConfig c =
                                                MonoGlowConfig.INSTANCE;

                                        c.stormClouds =
                                                !c.stormClouds;

                                        MonoGlowConfig.save();

                                        return feedback(
                                                context.getSource(),
                                                "Storm Clouds: "
                                                        + status(c.stormClouds)
                                        );
                                    })

                                    .then(
                                            ClientCommandManager
                                                    .literal("lightning")

                                                    .executes(context -> {

                                                        MonoGlowConfig c =
                                                                MonoGlowConfig.INSTANCE;

                                                        c.cloudLightning =
                                                                !c.cloudLightning;

                                                        MonoGlowConfig.save();

                                                        return feedback(
                                                                context.getSource(),
                                                                "Lightning: "
                                                                        + status(c.cloudLightning)
                                                        );
                                                    })
                                    )

                                    .then(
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

                                                                int value =
                                                                        IntegerArgumentType.getInteger(
                                                                                context,
                                                                                "value"
                                                                        );

                                                                MonoGlowConfig c =
                                                                        MonoGlowConfig.INSTANCE;

                                                                c.cloudQuality =
                                                                        value;

                                                                MonoGlowConfig.save();

                                                                return feedback(
                                                                        context.getSource(),
                                                                        "Cloud Quality: §f"
                                                                                + c.getCloudQualityName()
                                                                );
                                                            })
                                                    )
                                    )

                                    .then(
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

                                                                int value =
                                                                        IntegerArgumentType.getInteger(
                                                                                context,
                                                                                "value"
                                                                        );

                                                                MonoGlowConfig.INSTANCE.cloudDensity =
                                                                        value;

                                                                MonoGlowConfig.save();

                                                                return feedback(
                                                                        context.getSource(),
                                                                        "Cloud Density: §f"
                                                                                + value
                                                                                + "%"
                                                                );
                                                            })
                                                    )
                                    )

                                    .then(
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

                                                                int value =
                                                                        IntegerArgumentType.getInteger(
                                                                                context,
                                                                                "value"
                                                                        );

                                                                MonoGlowConfig.INSTANCE.cloudSpeed =
                                                                        value;

                                                                MonoGlowConfig.save();

                                                                return feedback(
                                                                        context.getSource(),
                                                                        "Cloud Speed: §f"
                                                                                + value
                                                                                + "%"
                                                                );
                                                            })
                                                    )
                                    )

                                    .then(
                                            ClientCommandManager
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
