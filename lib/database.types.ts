
export type Json = string | number | boolean | null | { [key: string]: Json | undefined } | Json[]

export type Database = {
  
  "graphql_public": {
          Tables: {
            [_ in never]: never
          }
          Views: {
            [_ in never]: never
          }
          Functions: {
            "graphql":
{ Args: { "extensions"?: Json,"operationName"?: string,"query"?: string,"variables"?: Json }; Returns: Json
                           }
          }
          Enums: {
            [_ in never]: never
          }
          CompositeTypes: {
            [_ in never]: never
          }
        },"public": {
          Tables: {
            "household_invites": {
                  Row: {
                    "code": string,"created_at": string,"created_by": string | null,"expires_at": string,"household_id": string,"used_at": string | null,"used_by": string | null
                  }
                  ComputedFields: never
                  Insert: {
                    "code": string,"created_at"?: string,"created_by"?: string | null,"expires_at"?: string,"household_id": string,"used_at"?: string | null,"used_by"?: string | null
                  }
                  Update: {
                    "code"?: string,"created_at"?: string,"created_by"?: string | null,"expires_at"?: string,"household_id"?: string,"used_at"?: string | null,"used_by"?: string | null
                  }
                  Relationships: [
                    {
      foreignKeyName: "household_invites_household_id_fkey"
      columns: ["household_id"]
isOneToOne: false
      referencedRelation: "households"
      referencedColumns: ["id"]
    }
                  ]
                },"household_members": {
                  Row: {
                    "household_id": string,"joined_at": string,"name": string | null,"user_id": string
                  }
                  ComputedFields: never
                  Insert: {
                    "household_id": string,"joined_at"?: string,"name"?: string | null,"user_id": string
                  }
                  Update: {
                    "household_id"?: string,"joined_at"?: string,"name"?: string | null,"user_id"?: string
                  }
                  Relationships: [
                    {
      foreignKeyName: "household_members_household_id_fkey"
      columns: ["household_id"]
isOneToOne: false
      referencedRelation: "households"
      referencedColumns: ["id"]
    }
                  ]
                },"households": {
                  Row: {
                    "created_at": string,"id": string,"updated_at": string
                  }
                  ComputedFields: never
                  Insert: {
                    "created_at"?: string,"id"?: string,"updated_at"?: string
                  }
                  Update: {
                    "created_at"?: string,"id"?: string,"updated_at"?: string
                  }
                  Relationships: [
                    
                  ]
                },"ingredients": {
                  Row: {
                    "category": Database["public"]['Enums']["shopping_item_category"] | null,"created_at": string,"household_id": string,"id": string,"name": string,"name_normalized": string,"tag": Database["public"]['Enums']["ingredient_tag"] | null,"updated_at": string
                  }
                  ComputedFields: never
                  Insert: {
                    "category"?: Database["public"]['Enums']["shopping_item_category"] | null,"created_at"?: string,"household_id"?: string,"id"?: string,"name": string,"name_normalized": string,"tag"?: Database["public"]['Enums']["ingredient_tag"] | null,"updated_at": string
                  }
                  Update: {
                    "category"?: Database["public"]['Enums']["shopping_item_category"] | null,"created_at"?: string,"household_id"?: string,"id"?: string,"name"?: string,"name_normalized"?: string,"tag"?: Database["public"]['Enums']["ingredient_tag"] | null,"updated_at"?: string
                  }
                  Relationships: [
                    {
      foreignKeyName: "ingredients_household_id_fkey"
      columns: ["household_id"]
isOneToOne: false
      referencedRelation: "households"
      referencedColumns: ["id"]
    }
                  ]
                },"meals": {
                  Row: {
                    "created_at": string,"date": string,"household_id": string,"id": string,"recipe_id": string,"servings": number,"updated_at": string,"user_id": string | null
                  }
                  ComputedFields: never
                  Insert: {
                    "created_at"?: string,"date": string,"household_id"?: string,"id"?: string,"recipe_id": string,"servings": number,"updated_at": string,"user_id"?: string | null
                  }
                  Update: {
                    "created_at"?: string,"date"?: string,"household_id"?: string,"id"?: string,"recipe_id"?: string,"servings"?: number,"updated_at"?: string,"user_id"?: string | null
                  }
                  Relationships: [
                    {
      foreignKeyName: "meal_recipe_id_fkey"
      columns: ["recipe_id"]
isOneToOne: false
      referencedRelation: "recipes"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "meals_household_id_fkey"
      columns: ["household_id"]
isOneToOne: false
      referencedRelation: "households"
      referencedColumns: ["id"]
    }
                  ]
                },"recipes": {
                  Row: {
                    "cooking_time": number | null,"created_at": string,"household_id": string,"id": string,"image_url": string | null,"instructions": Json | null,"last_time_done": string | null,"name": string,"preparation_time": number | null,"rest_time": number | null,"servings": number,"times_done": number,"type": Database["public"]['Enums']["recipe_type"],"updated_at": string,"user_id": string | null
                  }
                  ComputedFields: never
                  Insert: {
                    "cooking_time"?: number | null,"created_at"?: string,"household_id"?: string,"id"?: string,"image_url"?: string | null,"instructions"?: Json | null,"last_time_done"?: string | null,"name": string,"preparation_time"?: number | null,"rest_time"?: number | null,"servings": number,"times_done"?: number,"type": Database["public"]['Enums']["recipe_type"],"updated_at": string,"user_id"?: string | null
                  }
                  Update: {
                    "cooking_time"?: number | null,"created_at"?: string,"household_id"?: string,"id"?: string,"image_url"?: string | null,"instructions"?: Json | null,"last_time_done"?: string | null,"name"?: string,"preparation_time"?: number | null,"rest_time"?: number | null,"servings"?: number,"times_done"?: number,"type"?: Database["public"]['Enums']["recipe_type"],"updated_at"?: string,"user_id"?: string | null
                  }
                  Relationships: [
                    {
      foreignKeyName: "recipes_household_id_fkey"
      columns: ["household_id"]
isOneToOne: false
      referencedRelation: "households"
      referencedColumns: ["id"]
    }
                  ]
                },"recipes_to_ingredients": {
                  Row: {
                    "created_at": string,"ingredient_id": string,"quantity": number | null,"recipe_id": string,"unit": Database["public"]['Enums']["unit_type"] | null,"updated_at": string
                  }
                  ComputedFields: never
                  Insert: {
                    "created_at"?: string,"ingredient_id": string,"quantity"?: number | null,"recipe_id": string,"unit"?: Database["public"]['Enums']["unit_type"] | null,"updated_at": string
                  }
                  Update: {
                    "created_at"?: string,"ingredient_id"?: string,"quantity"?: number | null,"recipe_id"?: string,"unit"?: Database["public"]['Enums']["unit_type"] | null,"updated_at"?: string
                  }
                  Relationships: [
                    {
      foreignKeyName: "recipes_to_ingredients_ingredient_id_fkey"
      columns: ["ingredient_id"]
isOneToOne: false
      referencedRelation: "ingredients"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "recipes_to_ingredients_recipe_id_fkey"
      columns: ["recipe_id"]
isOneToOne: false
      referencedRelation: "recipes"
      referencedColumns: ["id"]
    }
                  ]
                },"shopping_items": {
                  Row: {
                    "category": Database["public"]['Enums']["shopping_item_category"],"checked": boolean,"created_at": string,"household_id": string,"id": string,"ingredient_id": string | null,"meal_date": string | null,"meal_id": string | null,"name": string,"quantity": number | null,"recipe_id": string | null,"unit": Database["public"]['Enums']["unit_type"] | null,"updated_at": string,"user_id": string | null
                  }
                  ComputedFields: never
                  Insert: {
                    "category": Database["public"]['Enums']["shopping_item_category"],"checked"?: boolean,"created_at"?: string,"household_id"?: string,"id"?: string,"ingredient_id"?: string | null,"meal_date"?: string | null,"meal_id"?: string | null,"name": string,"quantity"?: number | null,"recipe_id"?: string | null,"unit"?: Database["public"]['Enums']["unit_type"] | null,"updated_at": string,"user_id"?: string | null
                  }
                  Update: {
                    "category"?: Database["public"]['Enums']["shopping_item_category"],"checked"?: boolean,"created_at"?: string,"household_id"?: string,"id"?: string,"ingredient_id"?: string | null,"meal_date"?: string | null,"meal_id"?: string | null,"name"?: string,"quantity"?: number | null,"recipe_id"?: string | null,"unit"?: Database["public"]['Enums']["unit_type"] | null,"updated_at"?: string,"user_id"?: string | null
                  }
                  Relationships: [
                    {
      foreignKeyName: "shopping_items_household_id_fkey"
      columns: ["household_id"]
isOneToOne: false
      referencedRelation: "households"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "shopping_items_ingredient_id_fkey"
      columns: ["ingredient_id"]
isOneToOne: false
      referencedRelation: "ingredients"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "shopping_items_meal_id_fkey"
      columns: ["meal_id"]
isOneToOne: false
      referencedRelation: "meals"
      referencedColumns: ["id"]
    },{
      foreignKeyName: "shopping_items_recipe_id_fkey"
      columns: ["recipe_id"]
isOneToOne: false
      referencedRelation: "recipes"
      referencedColumns: ["id"]
    }
                  ]
                }
          }
          Views: {
            "upcoming_meals_shopping_items": {
                  Row: {
                    "category": Database["public"]['Enums']["shopping_item_category"] | null,"checked": boolean | null,"household_id": string | null,"ids": (string)[] | null,"meal_date": string | null,"name": string | null,"quantity": number | null,"unit": Database["public"]['Enums']["unit_type"] | null
                  }
                  ComputedFields: never
                  Relationships: [
                    
                  ]
                }
          }
          Functions: {
            "backfill_households":
{ Args: Record<PropertyKey, never>; Returns: undefined
                           },
"create_invite_code":
{ Args: Record<PropertyKey, never>; Returns: string
                           },
"create_solo_household":
{ Args: Record<PropertyKey, never>; Returns: string
                           },
"join_household":
{ Args: { "invite_code": string }; Returns: string
                           },
"leave_household":
{ Args: Record<PropertyKey, never>; Returns: string
                           },
"my_household_id":
{ Args: Record<PropertyKey, never>; Returns: string
                           },
"set_my_member_name":
{ Args: { "member_name": string }; Returns: undefined
                           }
          }
          Enums: {
            "cuisine_type": "chinese"|"japanese"|"korean"|"vietnamese"|"thai"|"indian"|"indonesian"|"malaysian"|"filipino"|"singaporean"|"taiwanese"|"tibetan"|"nepalese"|"italian"|"french"|"spanish"|"greek"|"german"|"british"|"irish"|"portuguese"|"hungarian"|"polish"|"russian"|"swedish"|"norwegian"|"danish"|"dutch"|"belgian"|"swiss"|"austrian"|"turkish"|"lebanese"|"iranian"|"israeli"|"moroccan"|"egyptian"|"syrian"|"iraqi"|"saudi"|"american"|"mexican"|"brazilian"|"peruvian"|"argentinian"|"colombian"|"venezuelan"|"caribbean"|"cuban"|"cajun"|"creole"|"canadian"|"ethiopian"|"nigerian"|"south_african"|"kenyan"|"ghanaian"|"senegalese"|"tanzanian"|"other","ingredient_tag": "chicken"|"pork"|"beef"|"fish"|"pasta"|"rice"|"potato"|"veau","meal_type": "breakfast"|"lunch"|"dinner"|"snack","recipe_type": "starter"|"main"|"side"|"dessert"|"sauce"|"drink","shopping_item_category": "fruits_vegetables"|"meat"|"fish"|"condiment"|"cereals"|"dairy_products"|"desserts"|"other","unit_type": "ml"|"cl"|"l"|"g"|"kg"|"tsp"|"tbsp"|"cup"|"piece"|"pinch"|"bunch"|"clove"|"can"|"package"|"slice"|"to_taste","unit_type_family": "weight"|"volume"|"other"
          }
          CompositeTypes: {
            [_ in never]: never
          }
        }
}

type DatabaseWithoutInternals = Omit<Database, '__InternalSupabase'>

type DefaultSchema = DatabaseWithoutInternals[Extract<keyof Database, "public">]

export type Tables<
  DefaultSchemaTableNameOrOptions extends
    | keyof (DefaultSchema["Tables"] & DefaultSchema["Views"])
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"] &
        DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Views"])
    : never = never
> = DefaultSchemaTableNameOrOptions extends { schema: keyof DatabaseWithoutInternals }
  ? (DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"] &
      DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Views"])[TableName] extends {
      Row: infer R
    }
    ? R
    : never
  : DefaultSchemaTableNameOrOptions extends keyof (DefaultSchema["Tables"] & DefaultSchema["Views"])
  ? (DefaultSchema["Tables"] & DefaultSchema["Views"])[DefaultSchemaTableNameOrOptions] extends {
      Row: infer R
    }
    ? R
    : never
  : never

export type TablesInsert<
  DefaultSchemaTableNameOrOptions extends
    | keyof DefaultSchema["Tables"]
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"]
    : never = never
> = DefaultSchemaTableNameOrOptions extends { schema: keyof DatabaseWithoutInternals }
  ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"][TableName] extends {
      Insert: infer I
    }
    ? I
    : never
  : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"]
  ? DefaultSchema["Tables"][DefaultSchemaTableNameOrOptions] extends {
      Insert: infer I
    }
    ? I
    : never
  : never

export type TablesUpdate<
  DefaultSchemaTableNameOrOptions extends
    | keyof DefaultSchema["Tables"]
    | { schema: keyof DatabaseWithoutInternals },
  TableName extends DefaultSchemaTableNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"]
    : never = never
> = DefaultSchemaTableNameOrOptions extends { schema: keyof DatabaseWithoutInternals }
  ? DatabaseWithoutInternals[DefaultSchemaTableNameOrOptions["schema"]]["Tables"][TableName] extends {
      Update: infer U
    }
    ? U
    : never
  : DefaultSchemaTableNameOrOptions extends keyof DefaultSchema["Tables"]
  ? DefaultSchema["Tables"][DefaultSchemaTableNameOrOptions] extends {
      Update: infer U
    }
    ? U
    : never
  : never

export type Enums<
  DefaultSchemaEnumNameOrOptions extends
    | keyof DefaultSchema["Enums"]
    | { schema: keyof DatabaseWithoutInternals },
  EnumName extends DefaultSchemaEnumNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions["schema"]]["Enums"]
    : never = never
> = DefaultSchemaEnumNameOrOptions extends { schema: keyof DatabaseWithoutInternals }
  ? DatabaseWithoutInternals[DefaultSchemaEnumNameOrOptions["schema"]]["Enums"][EnumName]
  : DefaultSchemaEnumNameOrOptions extends keyof DefaultSchema["Enums"]
  ? DefaultSchema["Enums"][DefaultSchemaEnumNameOrOptions]
  : never

export type CompositeTypes<
  PublicCompositeTypeNameOrOptions extends
    | keyof DefaultSchema["CompositeTypes"]
    | { schema: keyof DatabaseWithoutInternals },
  CompositeTypeName extends PublicCompositeTypeNameOrOptions extends {
    schema: keyof DatabaseWithoutInternals
  }
    ? keyof DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions["schema"]]["CompositeTypes"]
    : never = never
> = PublicCompositeTypeNameOrOptions extends { schema: keyof DatabaseWithoutInternals }
  ? DatabaseWithoutInternals[PublicCompositeTypeNameOrOptions["schema"]]["CompositeTypes"][CompositeTypeName]
  : PublicCompositeTypeNameOrOptions extends keyof DefaultSchema["CompositeTypes"]
  ? DefaultSchema["CompositeTypes"][PublicCompositeTypeNameOrOptions]
  : never

export const Constants = {
  "graphql_public": {
          Enums: {
            
          }
        },"public": {
          Enums: {
            "cuisine_type": ["chinese", "japanese", "korean", "vietnamese", "thai", "indian", "indonesian", "malaysian", "filipino", "singaporean", "taiwanese", "tibetan", "nepalese", "italian", "french", "spanish", "greek", "german", "british", "irish", "portuguese", "hungarian", "polish", "russian", "swedish", "norwegian", "danish", "dutch", "belgian", "swiss", "austrian", "turkish", "lebanese", "iranian", "israeli", "moroccan", "egyptian", "syrian", "iraqi", "saudi", "american", "mexican", "brazilian", "peruvian", "argentinian", "colombian", "venezuelan", "caribbean", "cuban", "cajun", "creole", "canadian", "ethiopian", "nigerian", "south_african", "kenyan", "ghanaian", "senegalese", "tanzanian", "other"],"ingredient_tag": ["chicken", "pork", "beef", "fish", "pasta", "rice", "potato", "veau"],"meal_type": ["breakfast", "lunch", "dinner", "snack"],"recipe_type": ["starter", "main", "side", "dessert", "sauce", "drink"],"shopping_item_category": ["fruits_vegetables", "meat", "fish", "condiment", "cereals", "dairy_products", "desserts", "other"],"unit_type": ["ml", "cl", "l", "g", "kg", "tsp", "tbsp", "cup", "piece", "pinch", "bunch", "clove", "can", "package", "slice", "to_taste"],"unit_type_family": ["weight", "volume", "other"]
          }
        }
} as const
