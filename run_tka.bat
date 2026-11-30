@echo off
title TKA Rail - Secure Gateway + Flutter Web Launcher
echo ================================================================
echo [TKA] Menyalakan Secure API Gateway (:8787) + Flutter Web (:5500)
echo [TKA] URL Supabase otomatis disembunyikan lewat localhost:8787
echo ================================================================
dart run tool/run_dev.dart %*

