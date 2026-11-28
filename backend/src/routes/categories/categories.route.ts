import { Router, RequestHandler } from "express";
import categoriesController from "../../controllers/categories/categories.controller";
import { authenticate } from "../../config/middleware/auth.middleware";

const router = Router();

// GET all categories (public)
router.get("/", categoriesController.getAll);

// CREATE category (admin only)
router.post("/", authenticate, categoriesController.create as RequestHandler);

// UPDATE category (admin only)
router.patch("/:id", authenticate, categoriesController.update as RequestHandler);

// DELETE category (admin only)
router.delete("/:id", authenticate, categoriesController.delete as RequestHandler);

export default router;
