import { Router, RequestHandler } from "express";
import notificationsController from "../../controllers/notifications/notifications.controller";
import { authenticate } from "../../config/middleware/auth.middleware";

const router = Router();

// GET my notifications
router.get("/", authenticate, notificationsController.getMyNotifications as RequestHandler);

// PATCH mark all as read
router.patch("/read-all", authenticate, notificationsController.markAllRead as RequestHandler);

export default router;
