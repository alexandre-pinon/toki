import { useIngredientList } from "@/contexts/IngredientListContext";
import { useRecipeList } from "@/contexts/RecipeListContext";
import { useShoppingList } from "@/contexts/ShoppingListContext";
import { useUpcomingMeals } from "@/contexts/UpcomingMealsContext";
import { useCallback } from "react";

export function useRefetchHouseholdData() {
  const { refetchShoppingList } = useShoppingList();
  const { refetchUpcomingMeals } = useUpcomingMeals();
  const { refetchRecipes } = useRecipeList();
  const { refetchIngredients } = useIngredientList();

  return useCallback(
    () =>
      Promise.all([
        refetchShoppingList(),
        refetchUpcomingMeals({ skipLoading: true }),
        refetchRecipes({ skipLoading: true }),
        refetchIngredients(),
      ]),
    [refetchShoppingList, refetchUpcomingMeals, refetchRecipes, refetchIngredients],
  );
}
