---
name: backend-laravel-php
description: Develop and test the Kube and Dana Laravel 12 PHP backends.
---

# Backend Laravel PHP

Use for `kube-platform` and `dana-platform5` (Laravel 12, PHP 8.2, `nwidart/laravel-modules`).

- Run from the platform root.
- Setup: `composer install`, copy `.env.example` to `.env`, `php artisan key:generate`, `php artisan migrate`.
- Serve: `php artisan serve`; queue: `php artisan queue:listen --tries=1`.
- Modules live in `Modules/`; permissions via `spatie/laravel-permission`; audits via `owen-it/laravel-auditing`.
- Format: `vendor/bin/pint`.
- Test: `php artisan config:clear` then `php artisan test`.
- Do not commit `.env` or `vendor/`.
