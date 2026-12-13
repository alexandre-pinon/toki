# Toki

A meal planner for a household: keep **Recipes**, plan **Meals** on dates, and get the **Shopping list** they need. The UI is French, the code is English. Terms shown in the app give their UI label.

## Planning

**Recipe** (UI: recette):
A reusable dish: its **Recipe ingredients**, steps, times, default **Servings** and the date it was last cooked.
_Avoid_: Dish, plat

**Recipe ingredient**:
An **Ingredient** with the quantity and unit one **Recipe** needs.
_Avoid_: Ingredient (when the quantity is meant)

**Recipe type**:
The course a **Recipe** is: starter, main, side, dessert, drink or sauce.
_Avoid_: Meal type

**Meal** (UI: repas):
One **Recipe** planned on a date for a number of **Servings**.
_Avoid_: Dish, slot

**Servings** (UI: portions):
How many people a **Recipe** or a **Meal** feeds. A **Meal**'s servings scale its **Recipe ingredients**.

**Upcoming meals**:
The **Meals** dated today or later. They feed the **Shopping list**.

## Shopping

**Ingredient** (UI: ingrédient):
A catalog entry for something you buy: name, **Category** and optional **Tag**.
_Avoid_: Product, food

**Category** (UI: catégorie):
The shop aisle an **Ingredient** sits in, which orders the **Shopping list**.
_Avoid_: Section, type

**Tag**:
The protein or cereal an **Ingredient** carries (chicken, pasta, …), used to filter **Recipes**.
_Avoid_: Category

**Shopping item**:
One line to buy. Either derived from an **Upcoming meal**, or added by hand.
_Avoid_: Grocery, item

**Shopping list** (UI: liste de courses):
The **Shopping items** of a **Household**, merged by **Ingredient** and unit, ordered by **Category**.

## Sharing

**Household** (UI: foyer):
The group of **Members** who share every **Recipe**, **Meal**, **Ingredient** and **Shopping item**. It owns that data, not the **Members** themselves.
_Avoid_: Team, family, account

**Member**:
A user in a **Household**. Every user is a **Member** of exactly one **Household**, and all **Members** have equal rights.
_Avoid_: Owner, admin

**Solo household**:
The **Household** a user gets at signup, with **Starter content** and one **Member**.

**Invite code** (UI: code):
A single-use code, valid 7 days, that lets a person join the inviter's **Household**. Joining drops the joiner's **Solo household**.
_Avoid_: Invitation link, token

**Starter content**:
The **Ingredients** and **Recipes** copied into each new **Household** so it does not start empty.
_Avoid_: Demo data

**Walkthrough**:
The swipe screens at first launch, ending on the choice between an **Invite code** and a **Solo household**.
_Avoid_: Onboarding, tutorial
