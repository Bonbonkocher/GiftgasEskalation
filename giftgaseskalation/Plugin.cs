using Assets.Scripts;
using Assets.Scripts.Objects;
using System;
using System.Reflection;
using Assets.Scripts.Atmospherics;
using Assets.Scripts.Objects.Entities;
using Assets.Scripts.Objects.Items;
using BepInEx;
using BepInEx.Configuration;
using HarmonyLib;
using UnityEngine;

namespace GiftgasEskalation
{
    [BepInPlugin("de.bonbonkocher.giftgaseskalation", "Giftgas-Eskalation", "1.0.0")]
    public class Plugin : BaseUnityPlugin
    {
        public static ConfigEntry<float> MinPressureKpa;
        public static ConfigEntry<float> Tier1Percent;
        public static ConfigEntry<float> Tier1Multiplier;
        public static ConfigEntry<float> Tier2Percent;
        public static ConfigEntry<float> Tier2Multiplier;
        public static ConfigEntry<float> Tier3Percent;
        public static ConfigEntry<float> Tier3Multiplier;
        public static ConfigEntry<float> MinBaseDamagePerTick;

        private void Awake()
        {
            MinPressureKpa = Config.Bind("General", "MinPressureKpa", 1.0f,
                "Mindest-Gesamtdruck in kPa, ab dem die Giftgas-Eskalation greift.");

            Tier1Percent = Config.Bind("Schwellenwerte", "Tier1Percent", 1.0f,
                "Stufe 1 ab diesem Giftgas-Anteil in Prozent.");
            Tier1Multiplier = Config.Bind("Schwellenwerte", "Tier1Multiplier", 1.0f,
                "Schadensmultiplikator fuer Stufe 1 (1.0 = Vanilla).");

            Tier2Percent = Config.Bind("Schwellenwerte", "Tier2Percent", 1.5f,
                "Stufe 2 ab diesem Giftgas-Anteil in Prozent.");
            Tier2Multiplier = Config.Bind("Schwellenwerte", "Tier2Multiplier", 2.0f,
                "Schadensmultiplikator fuer Stufe 2.");

            Tier3Percent = Config.Bind("Schwellenwerte", "Tier3Percent", 2.0f,
                "Stufe 3 ab diesem Giftgas-Anteil in Prozent.");
            Tier3Multiplier = Config.Bind("Schwellenwerte", "Tier3Multiplier", 3.0f,
                "Schadensmultiplikator fuer Stufe 3.");

            MinBaseDamagePerTick = Config.Bind("General", "MinBaseDamagePerTick", 0.05f,
                "Minimaler Grundschaden pro Tick bei niedrigem Druck (0.0 = reine Vanilla-Formel).");

            Harmony harmony = new Harmony("de.bonbonkocher.giftgaseskalation");
            harmony.PatchAll();

            Logger.LogInfo("Giftgas-Eskalation v1.0.0 geladen.");
        }
    }

    [HarmonyPatch(typeof(Lungs), nameof(Lungs.OnLifeTick))]
    public static class Lungs_OnLifeTick_Patch
    {
        private static readonly MethodInfo ToxinLevelGetter =
            AccessTools.PropertyGetter(typeof(Lungs), "ToxinLevel");

        static void Postfix(Lungs __instance)
        {
            if (__instance == null || __instance.InternalAtmosphere == null)
                return;

            Atmosphere atmos = __instance.InternalAtmosphere;
            float totalPressure = atmos.PressureGassesAndLiquids.ToFloat();

            if (totalPressure < Plugin.MinPressureKpa.Value)
                return;

            PressurekPa toxinPressureKpa = (PressurekPa)ToxinLevelGetter.Invoke(__instance, null);
            float toxinPressure = toxinPressureKpa.ToFloat();
            if (toxinPressure <= 0f)
                return;

            float toxinPercent = (toxinPressure / totalPressure) * 100f;

            float targetMultiplier = 0f;
            if (toxinPercent >= Plugin.Tier3Percent.Value)
                targetMultiplier = Plugin.Tier3Multiplier.Value;
            else if (toxinPercent >= Plugin.Tier2Percent.Value)
                targetMultiplier = Plugin.Tier2Multiplier.Value;
            else if (toxinPercent >= Plugin.Tier1Percent.Value)
                targetMultiplier = Plugin.Tier1Multiplier.Value;

            if (targetMultiplier <= 0f)
                return;

            float num = 1f / DifficultySetting.Current.LungDamageRate * 4f;
            float maxTickDamage = __instance.DamageState.MaxDamage / num;

            float vanillaBaseDamage = Mathf.Min(toxinPressure * 0.2f, maxTickDamage);
            float effectiveBaseDamage = Mathf.Max(vanillaBaseDamage, Plugin.MinBaseDamagePerTick.Value);

            bool vanillaApplied = toxinPressureKpa > Entity.ToxicPartialPressureForDamage;

            float extraDamage = vanillaApplied
                ? (effectiveBaseDamage * targetMultiplier) - vanillaBaseDamage
                : (effectiveBaseDamage * targetMultiplier);

            if (extraDamage > 0f)
            {
                __instance.DamageState.Damage(ChangeDamageType.Increment, extraDamage, DamageUpdateType.Toxic);
            }
        }
    }
}

