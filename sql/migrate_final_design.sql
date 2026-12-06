-- Upgrade the original schema in place. Oracle commits each DDL statement.
-- Check the data dictionary before each rename so setup can resume safely.
DECLARE
    PROCEDURE rename_object(kind VARCHAR2, old_name VARCHAR2, new_name VARCHAR2) IS
        old_count NUMBER;
        new_count NUMBER;
    BEGIN
        SELECT COUNT(*) INTO old_count FROM user_objects
        WHERE object_type = kind AND object_name = old_name;
        IF old_count = 0 THEN
            RETURN;
        END IF;
        SELECT COUNT(*) INTO new_count FROM user_objects
        WHERE object_type = kind AND object_name = new_name;
        IF new_count > 0 THEN
            RAISE_APPLICATION_ERROR(-20001, 'Both ' || old_name || ' and ' || new_name || ' exist.');
        END IF;
        EXECUTE IMMEDIATE 'RENAME ' || old_name || ' TO ' || new_name;
    END;

    PROCEDURE rename_column(tab VARCHAR2, old_name VARCHAR2, new_name VARCHAR2) IS
        found NUMBER;
    BEGIN
        SELECT COUNT(*) INTO found FROM user_tab_columns
        WHERE table_name = tab AND column_name = old_name;
        IF found > 0 THEN
            EXECUTE IMMEDIATE 'ALTER TABLE ' || tab || ' RENAME COLUMN ' || old_name || ' TO ' || new_name;
        END IF;
    END;

    PROCEDURE rename_constraint(tab VARCHAR2, old_name VARCHAR2, new_name VARCHAR2) IS
        found NUMBER;
    BEGIN
        SELECT COUNT(*) INTO found FROM user_constraints
        WHERE table_name = tab AND constraint_name = old_name;
        IF found > 0 THEN
            EXECUTE IMMEDIATE 'ALTER TABLE ' || tab || ' RENAME CONSTRAINT ' || old_name || ' TO ' || new_name;
        END IF;
    END;
BEGIN
    rename_object('TABLE', 'INVENTORY', 'STOCK');
    rename_object('TABLE', 'COOK_LOG', 'COOKING_LOG');
    rename_object('SEQUENCE', 'INVENTORY_SEQ', 'STOCK_SEQ');
    rename_object('SEQUENCE', 'COOK_LOG_SEQ', 'COOKING_LOG_SEQ');

    rename_column('INGREDIENT', 'UNIT', 'BASE_UNIT');
    rename_column('STOCK', 'INVENTORY_ID', 'STOCK_ID');
    rename_column('STOCK', 'REMAINING_QTY', 'QUANTITY');
    rename_column('STOCK', 'STORAGE', 'STORAGE_PLACE');
    rename_column('STOCK', 'EXPIRY_DATE', 'EXPIRES_ON');
    rename_column('RECIPE', 'COOKING_MINUTES', 'COOK_MINUTES');
    rename_column('RECIPE_INGREDIENT', 'REQUIRED_QTY', 'REQUIRED_QUANTITY');

    rename_constraint('STOCK', 'PK_INVENTORY', 'PK_STOCK');
    rename_constraint('COOKING_LOG', 'PK_COOK_LOG', 'PK_COOKING_LOG');
    rename_constraint('RECIPE_INGREDIENT', 'FK_ITEM_RECIPE', 'FK_RI_RECIPE');
    rename_constraint('RECIPE_INGREDIENT', 'FK_ITEM_INGREDIENT', 'FK_RI_INGREDIENT');
    rename_constraint('RECIPE_INGREDIENT', 'CK_REQUIRED_QTY', 'CK_RI_QUANTITY');

    FOR seq IN (
        SELECT sequence_name FROM user_sequences WHERE max_value = 2147483647
        AND sequence_name IN ('INGREDIENT_SEQ', 'STOCK_SEQ', 'RECIPE_SEQ', 'COOKING_LOG_SEQ')
    ) LOOP
        EXECUTE IMMEDIATE 'ALTER SEQUENCE ' || seq.sequence_name || ' MAXVALUE 9999999999';
    END LOOP;
END;
/
