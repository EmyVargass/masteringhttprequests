
# Project Charter: Smart Task Manager

## 1. What We're Building

A Flutter application called **Smart Task Manager** that allows users to manage tasks. The core functionality will involve:
- **Creating new tasks** by sending data to a server (POST request).
- **Retrieving task details** from the server (GET request).

This project will serve as a practical exercise for understanding the complete lifecycle of HTTP requests in a mobile app.

## 2. Architectural Decisions

- **Architecture:** We will follow a feature-first structure combined with principles of Clean Architecture. Each feature (e.g., `create_task`, `get_task`) will be self-contained in its own directory.
- **State Management:** We will start with the default Bloc pattern provided by Very Good CLI and adapt it as needed.
- **Dependencies:** We will introduce dependencies for HTTP requests (`http` package) and service location (`get_it`).

## 3. Learning Goals

- **Primary Goal:** Master the lifecycle of POST and GET HTTP requests in a Flutter app.
- **Secondary Goal:** Understand robust error handling for network operations (e.g., no internet, server errors).
- **Tertiary Goal:** Learn to structure a Flutter application for scalability and testability using a feature-first approach.
