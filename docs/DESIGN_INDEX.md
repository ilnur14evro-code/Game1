# Game1 · Game Design Document

Одиночная автономная игра для Android, вид от первого лица, единый регион с независимыми вылазками и физическим убежищем вне региона. Цикл игрока: выбрать цель, подготовить снаряжение, вынести добычу либо понести потери, затем перейти к торговле, заданиям и улучшениям.

|Область|Документы|
|---|---|
|Концепция, база, статус|[Исходная концепция](GAME_DESIGN.md), [аудит](PROJECT_AUDIT.md), [статус](PROJECT_STATUS.md), [решения](DESIGN_DECISIONS.md), [журнал](DESIGN_PROGRESS.md)|
|Исследование|[Механики аналогов](RESEARCH.md), [источники](SOURCES.md)|
|Архитектура и игровой цикл|[Системы](SYSTEM_ARCHITECTURE.md), [цикл](CORE_GAMEPLAY.md), [гибель и восстановление](DEATH_AND_RECOVERY.md)|
|Персонаж и бой|[Состояние](PLAYER_SYSTEMS.md), [навыки](SKILLS.md), [опыт](EXPERIENCE.md), [виртуальный бой](COMBAT_DESIGN.md), [экипировка](EQUIPMENT_BALANCE.md), [NPC](NPC_DESIGN.md), [боссы](BOSSES.md)|
|Предметы и добыча|[Сетка](INVENTORY.md), [предметы](ITEM_DATABASE.md), [официальный регистр ID](CONTENT_REGISTRY.md), [добыча](LOOT_SYSTEM.md), [таблицы](balance/LOOT_PROBABILITIES.md)|
|Регион|[Связи](WORLD_DESIGN.md), [паспорта](LOCATIONS.md), [выходы](EXTRACTION.md)|
|Убежище и контент|[План](HIDEOUT.md), [улучшения](HIDEOUT_UPGRADES.md), [торговцы](TRADERS.md), [каталоги](TRADER_ASSORTMENT.md), [квесты](QUEST_SYSTEM.md), [база квестов](QUEST_DATABASE.md), [производство](CRAFTING.md)|
|Баланс и эндгейм|[Экономика](ECONOMY.md), [реестр 2.1](balance/BALANCE_MASTER.md), [формулы](balance/FORMULAS.md), [таблицы опыта](balance/PROGRESSION_TABLES.md), [чувствительность](balance/ECONOMY_TESTS.md), [симуляции](balance/SIMULATION_RESULTS.md), [изменения](balance/BALANCE_CHANGELOG.md), [эксплойты](balance/EXPLOIT_ANALYSIS.md), [эндгейм](ENDGAME.md)|
|Android и графика|[Управление](MOBILE_CONTROLS.md), [интерфейсы](USER_INTERFACE.md), [сохранения](SAVE_SYSTEM.md), [вайпы](WIPE_SYSTEM.md), [художественное направление](ART_DIRECTION.md), [производительность](PERFORMANCE_BUDGET.md)|
|Передача в разработку|[План APK](DEVELOPMENT_ROADMAP.md), [инструкция для ИИ](IMPLEMENTATION_GUIDE.md), [валидация](DESIGN_VALIDATION.md), [открытые проверки](OPEN_QUESTIONS.md)|

Числа из документов фазы 2 сохраняются как контрольная база. Изменения 2.1 применяются по реестру. Результаты симуляции описывают аналитическую модель.
