<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('audit_logs', function (Blueprint $table): void {
            $table->engine = 'InnoDB';

            $table->id();
            $table->unsignedBigInteger('actor_user_id')->nullable();
            $table->string('actor_type', 32);
            $table->string('action', 64);
            $table->string('entity_type', 64);
            $table->string('entity_id', 64);
            $table->unsignedBigInteger('client_id')->nullable();
            $table->char('request_id', 36)->nullable();
            $table->dateTime('created_at', 6);
            $table->char('correlation_id', 36)->nullable();
            $table->unsignedBigInteger('causation_event_id')->nullable();
            $table->json('context_json');
            $table->string('ip_address', 45)->nullable();
            $table->text('user_agent')->nullable();
            $table->unsignedBigInteger('target_user_id')->nullable();

            $table->foreign('actor_user_id', 'audit_logs_actor_user_fk')
                ->references('id')
                ->on('users')
                ->restrictOnDelete();

            $table->foreign('target_user_id', 'audit_logs_target_user_fk')
                ->references('id')
                ->on('users')
                ->restrictOnDelete();

            $table->foreign('causation_event_id', 'audit_logs_causation_event_fk')
                ->references('id')
                ->on('audit_logs')
                ->restrictOnDelete();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('audit_logs');
    }
};
