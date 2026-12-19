import { RecipeType } from "../recipe/recipe-type";

export type Meal = {
  id: string;
  recipeId: string;
  date: Temporal.PlainDate;
  servings: number;
};

export type MealWithRecipe = {
  id: string;
  recipeId: string;
  date: Temporal.PlainDate;
  servings: number;
  recipe: {
    id: string;
    name: string;
    type: RecipeType;
    imageUrl?: string;
  };
};

export type MealCreateData = Omit<Meal, "id">;
