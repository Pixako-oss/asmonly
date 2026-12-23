struc Model
    .select_query resq 1
    .insert_query resq 1
    .update_query resq 1
    .delete_query resq 1
    .create_query resq 1
    .columns resq 1
    .count resq 1
endstruc

struc Column
    .name resq 1
    .type resq 1
endstruc

struc Record
    .model resq 1
    .id resb VALUE_SIZE
    .fields:
endstruc

%macro model 2
%define model_name %1
%define model_table %2
%define model_columns "`id`"
%define model_names ""
%define model_marks ""
%define model_changes ""
%define model_schema "`id` BIGINT NOT NULL AUTO_INCREMENT PRIMARY KEY"
%define model_separator ""
%assign model_count 0
struc %1
    .model resq 1
    .id resb VALUE_SIZE
%endmacro

%macro column 3
    .%1 resb VALUE_SIZE
%defstr column_name %1
%strcat model_columns model_columns, ",`", column_name, "`"
%strcat model_names model_names, model_separator, "`", column_name, "`"
%strcat model_marks model_marks, model_separator, "?"
%strcat model_changes model_changes, model_separator, "`", column_name, "`=?"
%strcat model_schema model_schema, ",`", column_name, "` ", %3
%define model_separator ","
%assign model_count model_count + 1
%xdefine %[model_name]_name_%[model_count] column_name
%xdefine %[model_name]_type_%[model_count] %2
%endmacro

%macro integer 1-2 ""
%strcat column_schema "BIGINT NOT NULL ", %2
    column %1, TYPE_INTEGER, column_schema
%endmacro

%macro varchar 2-3 ""
%defstr column_size %2
%strcat column_schema "VARCHAR(", column_size, ") NOT NULL ", %3
    column %1, TYPE_TEXT, column_schema
%endmacro

%macro longtext 1
    column %1, TYPE_TEXT, "LONGTEXT NOT NULL"
%endmacro

%macro endmodel 0
endstruc
%strcat %[model_name]_select "SELECT ", model_columns, " FROM `", model_table, "` WHERE "
%strcat %[model_name]_insert "INSERT INTO `", model_table, "` (", model_names, ") VALUES (", model_marks, ")"
%strcat %[model_name]_update "UPDATE `", model_table, "` SET ", model_changes, " WHERE `id`=?"
%strcat %[model_name]_delete "DELETE FROM `", model_table, "` WHERE `id`=?"
%strcat %[model_name]_create "CREATE TABLE IF NOT EXISTS `", model_table, "` (", model_schema, ") CHARACTER SET utf8mb4"
%xdefine %[model_name]_count model_count
extern %[model_name].model_object
%endmacro

%macro implement 1
string %%select, %1_select
string %%insert, %1_insert
string %%update, %1_update
string %%delete, %1_delete
string %%create, %1_create
string %%identifier, "id"
%assign column_index 1
%rep %1_count
string %1.column_%[column_index], %1_name_%[column_index]
%assign column_index column_index + 1
%endrep
[section .rodata]
align 8, db 0
%%columns: dq %%identifier, TYPE_INTEGER
%assign column_index 1
%rep %1_count
dq %1.column_%[column_index], %1_type_%[column_index]
%assign column_index column_index + 1
%endrep
%1.model_object: dq %%select, %%insert, %%update, %%delete, %%create, %%columns, %1_count
__SECT__
%endmacro

%macro record 2
[section .data]
align 8, db 0
%1: dq %2.model_object
times %2_size - 8 db 0
__SECT__
%endmacro

extern Model.migrate
extern Model.find
extern Model.find_by
extern Model.list
extern Model.next
extern Model.save
extern Model.delete
