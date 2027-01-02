import React, { useRef } from "react";
import { FaUserPlus, FaUserCheck } from "react-icons/fa";
import { Button } from "./Button";

interface FollowButtonProps {
  isFollowing: boolean;
  followsYou?: boolean;
  onToggle: () => Promise<void> | void;
  size?: "xs" | "sm" | "md";
}

export const FollowButton: React.FC<FollowButtonProps> = ({
  isFollowing,
  followsYou = false,
  onToggle,
  size = "sm",
}) => {
  const busy = useRef(false);

  const handleClick = async () => {
    if (busy.current) return;
    busy.current = true;
    try {
      await onToggle();
    } finally {
      busy.current = false;
    }
  };

  if (isFollowing) {
    return (
      <Button
        variant="outline"
        size={size === "md" ? "md" : "xs"}
        icon={<FaUserCheck size={11} className="text-ui-accent" />}
        onClick={handleClick}
        className="min-w-20 max-sm:min-h-11 text-ui-text-muted hover:text-ui-text"
      >
        Following
      </Button>
    );
  }

  return (
    <Button
      variant="secondary"
      size={size === "md" ? "md" : "xs"}
      icon={<FaUserPlus size={11} className="text-ui-accent" />}
      onClick={handleClick}
      className="min-w-20 max-sm:min-h-11 text-ui-text hover:text-ui-accent hover:border-ui-border-bold"
    >
      {followsYou ? "Follow Back" : "Follow"}
    </Button>
  );
};

export default FollowButton;
